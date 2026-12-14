*** Settings ***
Documentation       Shared resources for application testing

Resource            kvm.resource
Resource            ${Y}/common/common.resource


*** Variables ***
${Y}    ${CURDIR}


*** Keywords ***
Ensure Desktop Session
    [Documentation]    Wait for the desktop or log in if the greeter appears.
    ${login_required}    Wait Until Keyword Succeeds    120 seconds    1 second    Detect Login State
    IF    ${login_required}    Log In

Detect Login State
    [Documentation]    Return whether the VM is at the login screen rather than the desktop.
    ${desktop}    Run Keyword And Return Status    Match    ${X}/circle-of-friends.png    2
    IF    ${desktop}    RETURN    ${False}

    Match Text    Not listed    2
    RETURN    ${True}

Install Steam Snap
    [Documentation]    Install Steam in the guest terminal and leave it open.
    Open Terminal
    Run Sudo Command In Terminal    sudo snap install steam    timeout=600

Verify Steam Snap In Terminal
    [Documentation]    Require the installed field in snap info, not just a store listing.
    Run Simple Command    clear; LC_ALL=C timeout 15s snap info steam
    Match Text    regex:(?m)^installed:    20
