# playwright-cli と Chromium と日本語フォントのセット。これだけでブラウザテストができる。
# npm の @playwright/cli は使わず、同じ実装を呼ぶ playwright-core の `playwright cli` を使う。
# nixpkgs が用意したブラウザと版が必ず揃い、npm の依存を別に固定しなくて済む。
{ lib
, writeShellApplication
, writeText
, nodejs
, playwright-driver
, fontconfig
, liberation_ttf
, noto-fonts-cjk-sans
, noto-fonts-cjk-serif
, noto-fonts-color-emoji
}:
let
  # 動画の録画に使う ffmpeg も含まれる。
  browsers = playwright-driver.browsers-chromium;

  # どのマシンでも同じ描画になるよう、ホストのフォントと設定は見せない。
  # makeFontsConf は ~/.local/share/fonts を必ず含めるので使わない。
  fontsConf = writeText "playwright-cli-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <dir>${liberation_ttf}/share/fonts</dir>
      <dir>${noto-fonts-cjk-sans}/share/fonts</dir>
      <dir>${noto-fonts-cjk-serif}/share/fonts</dir>
      <dir>${noto-fonts-color-emoji}/share/fonts</dir>
      <cachedir prefix="xdg">fontconfig</cachedir>

      <!-- 言語指定のないページの漢字が韓国版や中国版の字形にならないよう、日本版だけを残す。 -->
      <selectfont>
        <rejectfont>
          ${lib.concatMapStringsSep "\n      "
            (family: ''<pattern><patelt name="family"><string>${family}</string></patelt></pattern>'')
            (lib.mapCartesianProduct ({ style, region }: "Noto ${style} CJK ${region}") {
              style = [ "Sans" "Sans Mono" "Serif" ];
              region = [ "KR" "SC" "TC" "HK" ];
            })}
        </rejectfont>
      </selectfont>

      <!-- conf.d を丸ごと読むと 50-user.conf がホストのフォント設定を取り込むので、必要なものだけ選ぶ。 -->
      ${lib.concatMapStringsSep "\n  "
        (name: "<include>${fontconfig.out}/etc/fonts/conf.d/${name}</include>")
        [
          "10-hinting-slight.conf"
          "10-sub-pixel-none.conf"
          "10-yes-antialias.conf"
          "11-lcdfilter-default.conf"
          "30-metric-aliases.conf" # Arial などを字幅の等しい Liberation に置き換える
          "45-generic.conf"
          "45-latin.conf"
          "49-sansserif.conf"
          "60-generic.conf"
          "60-latin.conf"
          "90-synthetic.conf"
        ]}

      <!-- フォント名の指定がないときは 49-sansserif.conf が sans-serif を補うので、その後に置く。 -->
      ${lib.concatMapStrings
        ({ generic, family }: ''
          <match target="pattern">
            <test name="family"><string>${generic}</string></test>
            <edit name="family" mode="prepend" binding="same"><string>${family}</string></edit>
          </match>
        '')
        [
          { generic = "sans-serif"; family = "Noto Sans CJK JP"; }
          { generic = "system-ui"; family = "Noto Sans CJK JP"; }
          { generic = "serif"; family = "Noto Serif CJK JP"; }
          { generic = "monospace"; family = "Noto Sans Mono CJK JP"; }
        ]}
    </fontconfig>
  '';
in
writeShellApplication {
  name = "playwright-cli";

  text = ''
    # HOME に書けないサンドボックスの中でも動くようにする。
    # ただし Unix ソケットを作れない環境では Chromium も playwright-cli も動かない。
    # Chromium は設定用、playwright-cli はデーモン管理用に書き込み先を必要とする。
    if [ ! -w "''${HOME:-/}" ]; then
      case "''${TMPDIR:-}" in
        /*) ;;
        "") TMPDIR=/tmp ;;
        *) TMPDIR="$PWD/$TMPDIR" ;;
      esac
      export TMPDIR
      export XDG_CACHE_HOME="$TMPDIR/playwright-cli/cache"
      export XDG_CONFIG_HOME="$TMPDIR/playwright-cli/config"
    fi

    # ホストのフォントと設定につながる経路をすべて塞ぐ。
    # XDG_DATA_* は空文字だと既定値（/usr/share など）に戻るので /dev/null を指す。
    unset FONTCONFIG_SYSROOT
    export FONTCONFIG_FILE=${fontsConf}
    export FONTCONFIG_PATH=/dev/null
    export XDG_DATA_HOME=/dev/null
    export XDG_DATA_DIRS=/dev/null
    export PLAYWRIGHT_BROWSERS_PATH=${browsers}
    # 未指定だと、システムにインストールされた Google Chrome を探しに行く。
    export PLAYWRIGHT_MCP_BROWSER="''${PLAYWRIGHT_MCP_BROWSER:-chromium}"

    exec ${lib.getExe nodejs} ${playwright-driver}/cli.js cli "$@"
  '';

  passthru = { inherit browsers fontsConf; };

  meta = {
    description = "playwright-cli bundled with Chromium and Japanese fonts";
    homepage = "https://github.com/microsoft/playwright";
    platforms = [ "x86_64-linux" "aarch64-linux" ];
  };
}
