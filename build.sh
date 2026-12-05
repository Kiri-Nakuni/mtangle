#!/bin/sh
# build.sh -- tangle.web + mtangle.ch から mtangle を作り、~/.local に入れる。
# 使い方:  ./build.sh            (ビルドとインストール)
#          PREFIX=... で入れ先を変えられる (既定は ~/.local)。
# 必要なもの: TeX Live (tie, tangle, kpsewhich), gcc, make, git, sh。bison/flex は不要。
# 理由は README.md を参照。
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
PREFIX=${PREFIX:-$HOME/.local}
WORK=${WORK:-$HERE/_build}
TS=$WORK/texlive-source
W2=$TS/texk/web2c

mkdir -p "$WORK"

# 1. texlive-source から必要な部分だけを取ってくる (sparse checkout)
if [ ! -d "$TS/.git" ]; then
  git clone -q --depth 1 --filter=blob:none --sparse \
    https://github.com/TeX-Live/texlive-source.git "$TS"
  (cd "$TS" && git sparse-checkout set --no-cone \
    '/build-aux/' '/m4/' '/texk/kpathsea/' \
    '/texk/web2c/web2c/' '/texk/web2c/lib/' '/texk/web2c/w2c/' \
    '/texk/web2c/*.h' '/texk/web2c/*.in')
fi

# 2. kpathsea (静的ライブラリ)。ビルドディレクトリ名は kpathsea でなければならない
#    (config.h が <kpathsea/c-auto.h> を探すため)。
if [ ! -f "$WORK/kpathsea/.libs/libkpathsea.a" ]; then
  mkdir -p "$WORK/kpathsea"
  (cd "$WORK/kpathsea" && "$TS/texk/kpathsea/configure" -q \
      --disable-shared --enable-static >cfg.log 2>&1 &&
   make -s libkpathsea.la >mk.log 2>&1)
fi
KPSE=$WORK/kpathsea/.libs/libkpathsea.a

# 3. web2c 全体の configure の代わりに、最小限の w2c/c-auto.h を置く
mkdir -p "$WORK/w2c"
cat > "$WORK/w2c/c-auto.h" <<'EOF'
#define HAVE_ASSERT_H 1
#define HAVE_ERRNO_H 1
#define HAVE_FLOAT_H 1
#define HAVE_LIMITS_H 1
#define HAVE_INTTYPES_H 1
#define HAVE_STDINT_H 1
#define HAVE_FSEEKO 1
#define HAVE_FTELLO 1
#define HAVE_GETTIMEOFDAY 1
#define HAVE_SYS_TIME_H 1
#define HAVE_LOCALE_H 1
#define HAVE_LANGINFO_H 1
#define HAVE_MKSTEMP 1
#define HAVE_MKDTEMP 1
#define SIZEOF_LONG 8
#define SIZEOF_OFF_T 8
#define SIZEOF_INT 4
#define WEB2CVERSION " (TeX Live, mtangle)"
EOF
CFLAGS="-O2 -w -DHAVE_CONFIG_H -I$WORK -I$W2 -I$TS/texk"

# 4. Pascal→C 変換器 (web2c, fixwrites)。パーサとレキサは生成済みの .c を使う
S=$W2/web2c
gcc $CFLAGS -I$S -o "$WORK/web2c" $S/main.c $S/web2c-parser.c $S/web2c-lexer.c $S/kps.c "$KPSE"
gcc $CFLAGS -I$S -o "$WORK/fixwrites" $S/fixwrites.c $S/kps.c "$KPSE"

# 5. libweb2c (web2c 製プログラムが使う小さな実行時ライブラリ)
mkdir -p "$WORK/libw"
(cd "$WORK/libw" && rm -f *.o libweb2c.a &&
 for f in main openclose uexit usage version printversion chartostring \
          eofeoln inputint input2int zround basechsuffix fprintreal setupvar; do
   gcc $CFLAGS -c "$W2/lib/$f.c"; done && ar rcs libweb2c.a *.o)

# 6. tangle → web2c → fixwrites → gcc
cd "$WORK"
# tangle.web に TeX Live の tangle.ch、その上に mtangle.ch を重ねる
tie -m mtangle.web "$HERE/tangle.web" "$HERE/tangle.ch" "$HERE/mtangle.ch" >/dev/null
tangle mtangle.web                          # mtangle.p ができる
cat "$S/common.defines" mtangle.p | ./web2c -hcpascal.h -cmtangle \
  | ./fixwrites mtangle > mtangle.c
if grep -q @error@ mtangle.c mtangle.h; then echo "web2c conversion failed" >&2; exit 1; fi
# -DTANGLE: help.h の TANGLEHELP (使い方の表示) を使うため
gcc $CFLAGS -DTANGLE -o mtangle mtangle.c libw/libweb2c.a "$KPSE" -lm

# 7. インストール。kpathsea は実行ファイルの場所から texmf.cnf を探すので、
#    TeX Live の外に置く場合は TEXMFCNF を教えるラッパーを介する。
mkdir -p "$PREFIX/libexec/mtangle" "$PREFIX/bin"
install -m 755 mtangle "$PREFIX/libexec/mtangle/mtangle"
cat > "$PREFIX/bin/mtangle" <<EOF
#!/bin/sh
: "\${TEXMFCNF:=\$(kpsewhich -var-value=TEXMFCNF)}"
export TEXMFCNF
exec "$PREFIX/libexec/mtangle/mtangle" "\$@"
EOF
chmod 755 "$PREFIX/bin/mtangle"
echo "installed: $PREFIX/bin/mtangle"
