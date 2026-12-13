# playwright-cli-ja

`playwright-cli`、Chromium、日本語フォントをまとめた Nix パッケージです。これだけで、日本語ページのブラウザテストとスクリーンショット撮影ができます。

```sh
nix run github:Hogeyama/playwright-cli-ja -- open https://example.com
nix run github:Hogeyama/playwright-cli-ja -- screenshot
nix run github:Hogeyama/playwright-cli-ja -- close
```

## devShell に入れる

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  inputs.playwright-cli-ja.url = "github:Hogeyama/playwright-cli-ja";

  outputs = { nixpkgs, playwright-cli-ja, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = [ playwright-cli-ja.packages.${system}.default ];
      };
    };
}
```

`inputs.nixpkgs.follows` は付けないことを勧めます。付けなければ Chromium とフォントの版が固定され、どのプロジェクトでも同じ描画になります。付ける場合は、`playwright cli` サブコマンドを持つ版の Playwright が nixpkgs に入っている必要があります（確認したのは 1.64.1 です）。

## フォント

| CSS の指定 | 使われるフォント |
|---|---|
| `sans-serif`、`system-ui` | Noto Sans CJK JP |
| `serif` | Noto Serif CJK JP |
| `monospace` | Noto Sans Mono CJK JP |
| Arial、Times New Roman など | 英数字は字幅の等しい Liberation、日本語は Noto |
| 絵文字 | Noto Color Emoji |

ホストにあるフォントと fontconfig の設定は使いません。

`<html lang="ja">` のないページでは、`sans-serif` と `serif` の英数字は Liberation になり、`serif` の日本語はゴシック体になります。日本語、中国語、韓国語以外では、アラビア語などフォントが入っていない文字は豆腐（□）になります。中国語と韓国語の漢字は日本の字形で表示されます。

## 制約

- 対応は Linux だけです。動作を確認したのは x86_64 で、aarch64 は未確認です。
- Unix ソケットを作れない環境では動きません。Claude Code の Bash サンドボックスの既定の設定もこれに当たります。
- 依存を含めて約 1 GB あります。

## テスト

```sh
nix flake check
```

実際に描画して、使われたフォントを調べます。nixpkgs を更新したときに実行してください。

## ライセンス

このリポジトリのファイルは MIT です。Chromium（Chrome for Testing）やフォントは含まず、ビルド時にそれぞれの配布元か Nix のキャッシュから取得します。それらには各々のライセンスが適用されます。ビルド結果を公開のバイナリキャッシュに置くと再配布になるので注意してください。
