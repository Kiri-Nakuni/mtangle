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

ASCII だけの入力では、本家 tangle と出力（`.p` と `.pool`）がバイト単位で一致します。
tangle.web・weave.web・tex.web で確認済み。

## 未対応

- 文字列の外（Pascal のコードやメタコメント `@{ @}` の中）に生のマルチバイト文字を書いた場合。
- 文字列の長さはバイト数で数える。`String too long` の判定や、文字列プールの長さもバイト数。
- UTF-8 前提。

## ライセンス

このリポジトリのファイル（mtangle.ch, build.sh など）は [MIT-0](LICENSE) です。
重ねる元の `tangle.web` は Knuth の、`tangle.ch` は TeX Live の条件に従います。
