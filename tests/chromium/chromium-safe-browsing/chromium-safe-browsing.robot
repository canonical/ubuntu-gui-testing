*** Settings ***
Documentation       Wiki "Safe Browsing": known bad sites are blocked with a warning

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Wait For Safe Browsing Components
    [Documentation]    Give the component updater time to fetch Safe Browsing data on first launch
    Open Chromium
    Go To URL    about:components    Safety Tips
    BuiltIn.Sleep    60

Check Phishing Warning
    [Documentation]    The phishing test page shows the dangerous site interstitial
    Go To URL    https://testsafebrowsing.appspot.com/s/phishing.html    Dangerous site    60

Check Malware Warning
    [Documentation]    The malware test page shows the dangerous site interstitial
    Go To URL    https://testsafebrowsing.appspot.com/s/malware.html    Dangerous site    60
