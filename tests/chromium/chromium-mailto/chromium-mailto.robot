*** Settings ***
Documentation       Wiki "Custom URL schemes handling": mailto: opens the default e-mail client

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Install Mail Client
    [Documentation]    Install neomutt as the default e-mail client
    Install Debian Package    neomutt

Open Mailto Link
    [Documentation]    Open a mailto: URL and accept the xdg-open handoff
    Open Chromium
    Go To URL    mailto:foobar@nospam.org

Check Mail Composer
    [Documentation]    Neomut opens a composer addressed to the mailto recipient
    Match Text    neomutt
    Match Text    To: foobar@nospam.org    120
