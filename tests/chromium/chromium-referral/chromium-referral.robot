*** Settings ***
Documentation       Wiki "Referral": omnibox searches carry the Ubuntu referral code

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Search From Omnibox
    [Documentation]    Search a word with the default search engine (Google)
    Open Chromium
    Go To URL    ubuntu
    Match Text    google.com    4

Check Referral Code
    [Documentation]    The search URL contains client=ubuntu-chr
    Keys Combo    Control_L    l
    Keys Combo    Control_L    c
    Open Terminal
    Keys Combo    Control_L  Shift_L  v
    Match Text    client=ubuntu-chr    5
