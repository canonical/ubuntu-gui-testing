*** Settings ***
Documentation       Wiki "Rendering": HTML5 feature detection and geolocation prompt

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Check HTML5 Test
    [Documentation]    html5test.co detects Chromium and reports a score
    Open Chromium
    Go To URL    https://html5test.co    Chrome    120
    Match Text    POINTS

Check Geolocation Prompt
    [Documentation]    A site requesting geolocation triggers a permission prompt which can be allowed
    Go To URL    https://browserleaks.com/geo
    Match Text    Know your location    60
    Click LEFT Button On "Allow while visiting the site"
    Match Text    Latitude    60
