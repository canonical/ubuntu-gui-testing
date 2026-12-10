*** Settings ***
Documentation       Wiki "About": about:version and about:gpu report sane values

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Set Up
    [Documentation]    Log in and install the Chromium snap under test
    Set Up Chromium Test

Check About Version
    [Documentation]    Version, user agent and snap profile directory are shown
    Open Chromium
    Go To URL    about:version    Chromium
    Match Text    User agent
    Match Text    Linux
    Match Text    snap/chromium/common/chromium/Default

Check About GPU
    [Documentation]    GPU status page renders. Hardware acceleration can only be judged on real hardware.
    Go To URL    about:gpu    Graphics Feature Status
    Match Text    Canvas
    Match Text    WebGL
    Close Chromium
