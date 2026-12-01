*** Settings ***
Documentation       Wiki "Downloads": download a tarball and use the downloads view

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Download Tarball
    [Documentation]    Download a tarball and check the downloads view (Ctrl+J)
    Open Chromium
    Go To URL    https://people.canonical.com/~npt/FlatSurfaces.tar
    Keys Combo    Control_L    j
    BuiltIn.Sleep    8
    Click LEFT Button On FlatSurfaces.tar


Open Downloaded File
    [Documentation]    Opens the download in Nautilus, who also unpacks it and sets focus to the unpacked directory file
    Match Text    Files
    Keys Combo    Left
    Keys Combo    Return
    BuiltIn.Sleep    1
    Keys Combo    Down
    Keys Combo    Return
    Match Text    index.theme
    Close Current Window
    Close Chromium
