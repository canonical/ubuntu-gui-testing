*** Settings ***
Documentation       Shared resources for the Chromium test plan
...                 (https://wiki.ubuntu.com/DesktopTeam/TestPlans/Chromium)

Resource            kvm.resource
Resource            ${Y}/common/common.resource


*** Variables ***
${Y}                    ${CURDIR}
${CHROMIUM_CHANNEL}     candidate
${DOWNLOADS}            ~/Downloads


*** Keywords ***
Set Up Chromium Test
    [Documentation]    Log in and install the Chromium snap; run once, by the first suite in a plan
    Log In
    Install Snap Package    chromium --channel=${CHROMIUM_CHANNEL}
    Open Terminal
    Run Simple Command    rm -rf ~/snap/chromium

Open Chromium
    [Documentation]    Start Chromium, optionally with environment variables or extra arguments
    [Arguments]    ${prefix}=${EMPTY}    ${args}=${EMPTY}
    Start Application    ${prefix} /snap/bin/chromium ${args}
    Match Text    New Tab    60

Close Chromium
    [Documentation]    Quit every Chromium window
    Run Simple Command  pkill chrom
    BuiltIn.Sleep    2

Go To URL
    [Documentation]    Navigate the current tab to the given URL and optionally wait for some text
    [Arguments]    ${url}    ${expected}=${EMPTY}    ${timeout}=60
    Keys Combo    Control_L    l
    Type String    ${url}
    Keys Combo    Return
    IF    $expected    Match Text    ${expected}    ${timeout}

Open URL In New Tab
    [Documentation]    Open a new tab, navigate to the given URL and optionally wait for some text
    [Arguments]    ${url}    ${expected}=${EMPTY}    ${timeout}=60
    Keys Combo    Control_L    t
    Go To URL    ${url}    ${expected}    ${timeout}

Reload Page
    [Documentation]    Reload the current tab
    Keys Combo    F5
    BuiltIn.Sleep    2

Accept External Protocol Dialog
    [Documentation]    Accept Chromium's "Open xdg-open?" dialog shown for custom URL schemes
    Match Text    Open xdg-open    30
    Click LEFT Button On "Open xdg-open"

# Can't really match for text because all the buttons are mentioned textually
# in the consent dialogue before being shown themselves
Dismiss Google Consent If Shown
    [Documentation]    Reject the Google/YouTube cookie consent page, if one is displayed
    Match Text    Cookie    30
    Move Pointer To ${Y}/reject-all.png
    EzClick
    #Keys Combo    Tab
    #Keys Combo    Tab
    #Keys Combo    Tab
    #Keys Combo    Tab
    #Keys Combo    Return

Command Should Succeed
    [Documentation]    Run a command in a fresh terminal and assert it exits 0.
    ...                The marker is computed by the shell so that the typed command itself can never match it.
    [Arguments]    ${command}
    Open Terminal
    Run Simple Command    clear; ( ${command} ) && echo CMD-OK-$((40+2)) || echo CMD-FAILED-$((40+2))
    Match Text    CMD-OK-42    60
    Close Terminal

Command Output Should Contain
    [Documentation]    Run a command in a fresh terminal and assert its output contains the given text
    [Arguments]    ${command}    ${expected}
    Command Should Succeed    ${command} | tee /dev/tty | grep -qF -- '${expected}'

Command Output Should Not Contain
    [Documentation]    Run a command in a fresh terminal and assert its output does not contain the given text
    [Arguments]    ${command}    ${unexpected}
    Command Should Succeed    ! ${command} | tee /dev/tty | grep -qF -- '${unexpected}'

Default Browser Should Be
    [Documentation]    Assert the desktop file registered as the default web browser
    [Arguments]    ${desktop_file}
    Command Output Should Contain    xdg-settings get default-web-browser    ${desktop_file}

Default Browser Should Not Be
    [Documentation]    Assert the desktop file is not registered as the default web browser
    [Arguments]    ${desktop_file}
    Command Output Should Not Contain    xdg-settings get default-web-browser    ${desktop_file}

Set Default Browser
    [Documentation]    Change the default web browser like the Settings app does
    [Arguments]    ${desktop_file}
    Command Should Succeed    xdg-settings set default-web-browser ${desktop_file}
