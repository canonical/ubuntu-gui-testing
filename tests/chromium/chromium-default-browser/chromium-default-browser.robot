*** Settings ***
Documentation       Wiki "Default browser": making Chromium the default and reflecting external changes

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Check Chromium Is Not Default
    [Documentation]    Chromium is not the default browser out of the box
    Default Browser Should Not Be    chromium_chromium.desktop

Make Chromium Default From Settings Page
    [Documentation]    The "Make default" button registers Chromium as the default browser
    Open Chromium
    Go To URL    about:settings/defaultBrowser    Make default
    Click LEFT Button On "Make default"
    ${confirm}    Run Keyword And Return Status    Match Text    Yes    10
    IF    ${confirm}    Click LEFT Button On Yes
    Match Text    Chromium is your default browser    30
    Close Chromium
    Default Browser Should Be    chromium_chromium.desktop

Change Default Back To Firefox
    [Documentation]    Chromium notices it is no longer the default browser
    Set Default Browser    firefox_firefox.desktop
    Open Chromium
    Go To URL    about:settings/defaultBrowser    Make default
    Close Chromium

Change Default To Chromium Externally
    [Documentation]    Chromium notices it was made the default browser from outside
    Set Default Browser    chromium_chromium.desktop
    Open Chromium
    Go To URL    about:settings/defaultBrowser    Chromium is your default browser
    Ensure "Make default" Does Not Match

Cleanup Change Back To Firefox
    Set Default Browser    firefox_firefox.desktop
