*** Settings ***
Documentation       Wiki "WebRTC": screen capture through xdg-desktop-portal (camera and microphone need hardware)

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Start Screen Capture
    [Documentation]    Request screen capture on the WebRTC landing page
    Open Chromium
    Go To URL    https://mozilla.github.io/webrtc-landing/gum_test.html    Screen
    Keys Combo    F11
    Match Text    Screen
    Click LEFT Button On "Screen"

Share Entire Screen
    [Documentation]    Pick the whole screen in the GNOME portal dialog
    Match Text    Entire Screen    30
    Click LEFT Button On "Entire Screen"

Pick Share in the portal dialog
    Match Text   Share Screen     30
    Keys Combo    Tab
    Keys Combo    Tab
    Keys Combo    Return
    BuiltIn.Sleep    2
    Click LEFT Button On "Share"

Check Sharing Is Active
    [Documentation]    Chromium shows its sharing indicator bar
    Match Text    sharing your screen    30
    Click LEFT Button On "Stop sharing"
