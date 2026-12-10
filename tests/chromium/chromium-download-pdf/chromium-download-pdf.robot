*** Settings ***
Documentation       Wiki "Downloads": PDFs render in the built-in viewer and can be saved

Resource            ${Z}/../chromium.resource

Test Tags           robot:exit-on-failure    # robocop: off=tag-with-reserved-word


*** Variables ***
${Z}    ${CURDIR}


*** Test Cases ***
Open PDF
    [Documentation]    The sample PDF opens in the current tab
    Open Chromium
    Go To URL    https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf    Dummy PDF file

Zoom And Scroll PDF
    Click LEFT Button On "Dummy PDF file"
    Keys Combo    Control_L    0
    Keys Combo    Control_L    equal
    Match Text    110%    15
    Keys Combo    Control_L    minus
    Match Text    100%    15
    Keys Combo    Next
    Keys Combo    Prior
    Match Text    Dummy PDF file

Save PDF
    [Documentation]    Ctrl+S saves the PDF to disk
    Keys Combo    Control_L    s
    Match Text    Save    30
    BuiltIn.Sleep    1
    Keys Combo    Return
    BuiltIn.Sleep    3
    Command Output Should Contain    file ${DOWNLOADS}/dummy.pdf    PDF document
