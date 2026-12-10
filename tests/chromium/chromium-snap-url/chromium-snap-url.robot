*** Settings ***
Documentation       Wiki "Custom URL schemes handling": snap:// links open the software store

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Open Snap Link
    [Documentation]    Open the snap:// URL used by the "View in Desktop store" button on snapcraft.io
    # Typed snap:// URLs are classified as searches by the omnibox, so pass the URL on the command line
    Start Application    /snap/bin/chromium snapcraft.io/chromium

Check Store Details Page
    Match Text  Canonical Snapcraft
    Keys Combo  F11
    BuiltIn.Sleep  1
    Move Pointer To "Install"
    EzClick
    BuiltIn.Sleep  1
    Move Pointer To "View"
    EzClick
    Move Pointer To "Open xdg-open"
    EzClick
    Match Text        Open With        4
    Keys Combo  Return
    Match Text        App Center        3
    Match Text        Featured        3
    Match Text        chromium        3
