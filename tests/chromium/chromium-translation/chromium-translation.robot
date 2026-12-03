*** Settings ***
Documentation       Wiki "Translation": foreign pages offer translation to the session language

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Open Foreign Page
    [Documentation]    Visit the Romanian Wikipedia
    Open Chromium
    Go To URL    https://ro.wikipedia.org    Wikipedia

Translate Page
    [Documentation]    The translate bubble suggests Romanian to English and translates the page
    Match Text    Romanian    60
    Click LEFT Button On English
    Match Text    Welcome    60
