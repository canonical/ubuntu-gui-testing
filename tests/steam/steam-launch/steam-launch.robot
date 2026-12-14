*** Settings ***
Documentation       Smoke test for launching the Steam snap to its sign-in screen.
Resource            ../steam.resource


*** Test Cases ***
Launch Steam To Sign In
    [Documentation]    Install and launch Steam, then verify that the account name and password prompts appear.
    Ensure Desktop Session
    Install Steam Snap
    Start Application    /snap/bin/steam
    Match Text    regex:(?im)^sign in with account name$    600
    Match Text    regex:(?im)^password$    10
