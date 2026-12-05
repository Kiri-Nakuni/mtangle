# mtangle

TeX Live (web2c) の TANGLE を、UTF-8 のマルチバイト文字（日本語など）に対応させる change ファイルです。
WEAVE 側は [mweave](https://github.com/Kiri-Nakuni/mweave) を使ってください。

## 使い方

```sh
./build.sh          # ビルドして ~/.local/bin/mtangle に入れる (PREFIX=... で変更可)
mtangle foo.web     # foo.p (と foo.pool) ができる
```

`tangle.web`（Knuth）と `tangle.ch`（TeX Live）はこのリポジトリに含めていません。
[CTAN](https://ctan.org/pkg/tangle) と [texlive-source](https://github.com/TeX-Live/texlive-source/tree/trunk/texk/web2c) から入手し、`build.sh` と同じディレクトリに置いてください。

## 構成

```
tangle.web           Knuth の原典（変更しない）
  + tangle.ch        TeX Live (web2c) の change ファイル（変更しない）
    + mtangle.ch     マルチバイト対応の差分だけ
```

`tie -m mtangle.web tangle.web tangle.ch mtangle.ch` で重ねる。

## 何が壊れていて、どう直したか

TANGLE は置換テキストを `tok_mem` に8ビットのバイト列で持っている。
`@'200` 以上のバイトは「識別子・モジュール名・モジュール番号を指す2バイトのトークン」の1バイト目として扱われる。
そのため、`'...'` の文字列や `@=...@>` の中の UTF-8 のバイトがトークンと取り違えられ、文字化けや `! Not present: <IMPOSSIBLE>` のエラーになっていた。

→ 文字列の中の `@'200` 以上のバイト（と `@'1` 自身）は、エスケープ用のバイト `raw_mark`（`@'1`）を前に付けて格納する。
`get_output` はそれを見たら、次のバイトをそのまま返す。
マクロの引数をコピーする処理も、このペアを分けずに運ぶようにした。

| 書いた場所 | 本家 tangle | mtangle |
|---|---|---|
| `'こんにちは'` | 壊れる | そのまま出る |
| `@d x=='まだ'` 経由 | `{:4993}` などに化ける | そのまま出る |
| パラメータ付きマクロの引数の中の文字列 | 壊れる | そのまま出る |
| `@=...@>` | 壊れる | そのまま出る |
| `"ダブル"`（文字列プール） | もともと正しい（長さはバイト数） | 同じ |
| `{コメント}` | tangle はコメントを出力しないので無関係 | 同じ |

ASCII だけの入力では、本家 tangle と出力（`.p` と `.pool`）がバイト単位で一致する。
tangle.web・weave.web・tex.web で確認済み。

## ビルドに何が要るか（`build.sh` が全部やる）

web2c 版の TANGLE は、Pascal を **web2c という変換器で C に変換して** gcc でコンパイルする。
TeX Live のバイナリ配布には変換の道具が入っていないので、texlive-source から必要な部分だけを `_build/` に取ってくる。

| 要るもの | なぜ |
|---|---|
| `web2c`, `fixwrites`（texk/web2c/web2c/） | Pascal → C の変換器。生成済みの parser/lexer の `.c` があるので bison/flex は不要 |
| `common.defines` | web2c に型や関数名を教える |
| kpathsea（静的ライブラリ） | ファイル探索。システムの libkpathsea にはヘッダが無いので自前でビルドする |
| libweb2c（texk/web2c/lib/ の数ファイル） | `main()` など、web2c 製プログラム共通の実行時ルーチン |
| `w2c/c-auto.h` | 本来は web2c 全体の configure が作る。必要な数行を手で書いて置く |
| `-DTANGLE` | help.h の `TANGLEHELP`（`--help` の文面）を使うため。文面は tangle のまま |

`~/.local/bin/mtangle` は、`TEXMFCNF` を設定してから本体（`~/.local/libexec/mtangle/mtangle`）を呼ぶラッパー。
kpathsea は実行ファイルの場所から texmf.cnf を探すので、TeX Live の外に置くとこれが要る。

## 未対応

- 文字列の外（Pascal のコードやメタコメント `@{ @}` の中）に生のマルチバイト文字を書いた場合。
- 文字列の長さはバイト数で数える。`String too long` の判定や、文字列プールの長さもバイト数。
- UTF-8 前提。

## ライセンス

このリポジトリのファイル（mtangle.ch, build.sh など）は [MIT-0](LICENSE) です。
重ねる元の `tangle.web` は Knuth の、`tangle.ch` は TeX Live の条件に従います。
