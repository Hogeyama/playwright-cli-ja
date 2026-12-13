# 実際に Chromium で描画し、使われたフォントを調べる。
{ runCommand, playwright-cli, dejavu_fonts, python3, jq }:
runCommand "playwright-cli-fonts-test"
{
  nativeBuildInputs = [ playwright-cli python3 jq ];
}
  ''
    # ホストに別のフォントがある状況を作る。これが使われたら隔離に失敗している。
    export HOME=$PWD/home
    export XDG_DATA_HOME=$HOME/.local/share
    mkdir -p $XDG_DATA_HOME $HOME/.config/fontconfig
    cp -r ${dejavu_fonts}/share/fonts $XDG_DATA_HOME/fonts
    echo "<fontconfig><dir>$XDG_DATA_HOME/fonts</dir></fontconfig>" > $HOME/.config/fontconfig/fonts.conf

    cp ${./fonts.js} fonts.js
    mkdir www
    cp ${./fonts.html} www/nolang.html
    sed 's/<html>/<html lang="ja">/' www/nolang.html > www/ja.html
    python3 -m http.server 8123 --bind 127.0.0.1 --directory www 2>/dev/null &
    server=$!
    until (: < /dev/tcp/127.0.0.1/8123) 2>/dev/null; do sleep 0.1; done

    mkdir $out
    for page in nolang ja; do
      playwright-cli open "http://127.0.0.1:8123/$page.html"
      playwright-cli --raw run-code --filename=fonts.js > $out/$page.json
      playwright-cli screenshot --filename=$page.png
      cp $page.png $out/
      playwright-cli close
      echo "$page:"; jq . $out/$page.json
    done
    kill $server

    check() { jq -e "$2" $out/$1.json > /dev/null || { echo "FAIL ($1): $2"; exit 1; }; }

    # 言語指定がなくても、漢字は日本版の字形になる。
    for page in nolang ja; do
      check $page 'length == 8 and all(.[]; any(.[]; test("^Noto (Sans|Sans Mono|Serif) CJK JP$")))'
      check $page '[.[][]] - ["Noto Sans CJK JP", "Noto Sans Mono CJK JP", "Noto Serif CJK JP",
        "Noto Color Emoji", "Liberation Sans", "Liberation Serif"] == []'
      check $page '.monospace == ["Noto Sans Mono CJK JP"]'
      check $page '.["system-ui"] == ["Noto Sans CJK JP"]'
      check $page '.arial == ["Liberation Sans", "Noto Sans CJK JP"]'
      check $page '.emoji | index("Noto Color Emoji")'
    done
    check ja '.["sans-serif"] == ["Noto Sans CJK JP"]'
    check ja '.serif == ["Noto Serif CJK JP"]'
  ''
