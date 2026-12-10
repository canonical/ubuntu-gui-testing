*** Settings ***
Documentation       Wiki "Video playback": 360 video plays, goes fullscreen and inhibits screen blanking

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Play Video
    [Documentation]    Open the video
    Open Terminal
    Run Simple Command    rm -rf ~/snap/chromium
    Open Chromium
    Go To URL    https://www.youtube.com/watch?v=0D7hFHfLEyk
    Dismiss Google Consent If Shown

Check Idle Is Inhibited While Playing
    [Documentation]    GNOME reports the session as idle-inhibited (flag 8) during playback
    Command Output Should Contain
    ...    gdbus call --session --dest org.gnome.SessionManager --object-path /org/gnome/SessionManager --method org.gnome.SessionManager.IsInhibited 8
    ...    true

Pause Video
    [Documentation]    Pausing releases the idle inhibitor
    Keys Combo    k
    BuiltIn.Sleep    5
    Command Output Should Contain
    ...    gdbus call --session --dest org.gnome.SessionManager --object-path /org/gnome/SessionManager --method org.gnome.SessionManager.IsInhibited 8
    ...    false
