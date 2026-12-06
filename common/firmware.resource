*** Settings ***
Documentation       Shared keywords for the OVMF firmware menus

Resource            kvm.resource


*** Variables ***
${FW_SELECTED_COLOR}        152,152,152
${FW_TEXT_ROW_HEIGHT}       19


*** Keywords ***
Press ${key} Until Match Text
    [Documentation]    Repeatedly press a key until the given text is matched
    [Arguments]    ${text}    ${color}=None    ${timeout}=2    ${retries}=10
    FOR    ${_}    IN RANGE    ${retries}
        ${match}=    Run Keyword And Return Status    Match Text    ${text}    color=${color}    timeout=${timeout}
        IF    ${match}    RETURN
        Keys Combo    ${key}
    END
    Fail

Enter Firmware Settings
    [Documentation]    Enter Firmware Settings from GRUB
    Match Text    GRUB
    Type String    cfwsetup
    Keys Combo    Return
    Match Text    Standard PC    60

Toggle Secure Boot
    [Documentation]    Toggle Secure Boot in Firmware Settings
    Press Down Until Match Text    Device Manager    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
    Press Down Until Match Text    Secure Boot Configuration    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
    Press Down Until Match Text    Toggle Checkbox    color=${FW_SELECTED_COLOR}
    Keys Combo    space
    Match Text    Configuration changed
    Keys Combo    space
    Save Firmware Changes And Select Continue
    Match Text    Configuration changed
    Keys Combo    Return

Wait For Firmware Front Page
    [Documentation]    Wait for the firmware front page after a reboot to firmware setup.
    ...    OVMF from edk2-stable202505 on opens its boot menu instead, where
    ...    EFI Firmware Setup leads to the front page.
    FOR    ${_}    IN RANGE    60
        Restart Video Input
        ${front_page}=    Run Keyword And Return Status    Match Text    Device Manager    5
        IF    ${front_page}    RETURN
        ${boot_menu}=    Run Keyword And Return Status    Match Text    Please select boot device    1
        IF    ${boot_menu}    Open Firmware Setup From Boot Menu
    END
    Fail    The firmware front page did not open

Open Firmware Setup From Boot Menu
    [Documentation]    Choose EFI Firmware Setup in OVMF's boot menu.
    ...    The menu opens on its first entry and draws every entry in the same
    ...    text color, so count the text rows from the title to EFI Firmware Setup.
    ...    A border row separates the title from the first entry.
    ${title}=    Get Text Position    Please select boot device
    ${entry}=    Get Text Position    EFI Firmware Setup
    ${downs}=    Evaluate    round(($entry[1] - $title[1]) / ${FW_TEXT_ROW_HEIGHT}) - 2
    FOR    ${_}    IN RANGE    ${downs}
        Keys Combo    Down
    END
    Keys Combo    Return

Confirm Firmware TPM Prompt
    [Documentation]    Approve OVMF's physical presence confirmation prompt with F12 and wait for it to clear.
    FOR    ${_}    IN RANGE    24
        Restart Video Input
        ${prompt}=    Run Keyword And Return Status    Match Text    Press F12    5
        IF    ${prompt}    BREAK
    END
    IF    not ${prompt}
        Fail    Firmware TPM confirmation prompt did not appear
    END
    FOR    ${_}    IN RANGE    10
        Keys Combo    F12
        BuiltIn.Sleep    1
        Restart Video Input
        ${still_shown}=    Run Keyword And Return Status    Match Text    Press F12    2
        IF    not ${still_shown}    RETURN
    END
    Fail    Firmware TPM confirmation prompt did not clear after pressing F12

Clear TPM
    [Documentation]    Request a TPM clear from the firmware front page, then confirm it
    ...    when the firmware asks after the reset
    Open Firmware TCG2 Configuration
    Keys Combo    Return
    # The color check can't find the popup's highlight, but the firmware lists
    # the operations in a fixed order, with the clear three rows below No Action
    Match Text    ClearControl
    FOR    ${_}    IN RANGE    3
        Keys Combo    Down
    END
    Keys Combo    Return
    Match Text    ClearControl    color=${FW_SELECTED_COLOR}
    Save Firmware Changes And Select Continue
    Match Text    Configuration changed
    Keys Combo    Return
    Confirm Firmware TPM Prompt

Enable SHA256 PCR Bank In Firmware
    [Documentation]    Enable the SHA256 PCR bank in OVMF TCG2 Configuration and approve the PPI prompt.
    Open Firmware TCG2 Configuration
    # PCR Bank: SHA1 is the first checkbox row below No Action, and PCR Bank: SHA256 is one row below it
    Press Down Until Match Text    Toggle Checkbox    color=${FW_SELECTED_COLOR}    retries=15
    Keys Combo    Down
    Keys Combo    space
    Save Firmware Changes And Select Continue
    ${cfg_changed}=    Run Keyword And Return Status    Match Text    Configuration changed    10
    IF    ${cfg_changed}
        Keys Combo    Return
    ELSE
        Reset System From Firmware Front Page
    END
    Confirm Firmware TPM Prompt

Exit Firmware Setup Via Continue
    [Documentation]    Leave the firmware setup front page via Continue without resetting the session.
    Wait For Firmware Front Page
    Press Down Until Match Text    Continue    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
    ${boot_menu}=    Run Keyword And Return Status    Match Text    Please select boot device    10
    IF    ${boot_menu}    Keys Combo    Escape

Reset System From Firmware Front Page
    [Documentation]    Reset the machine from the firmware front page to start a clean boot session.
    Wait For Firmware Front Page
    Press Down Until Match Text    Cold reset    retries=10
    Keys Combo    Return

Open Firmware TCG2 Configuration
    [Documentation]    Navigate from the firmware front page to TCG2 Configuration's operation row.
    [Tags]    robot:private
    Press Down Until Match Text    Device Manager    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
    # OCR scores "TCG2 Configuration" close to the other "... Configuration" entries
    Press Down Until Match Text    TCG2    color=${FW_SELECTED_COLOR}    retries=20
    Keys Combo    Return
    # A one-of row highlights its value, not its label
    Press Down Until Match Text    No Action    color=${FW_SELECTED_COLOR}    retries=25

Save Firmware Changes And Select Continue
    [Documentation]    Save changes with F10, return to the front page and choose Continue.
    [Tags]    robot:private
    Keys Combo    F10
    Match Text    Save configuration changes?
    Keys Combo    y
    Keys Combo    Esc
    Keys Combo    Esc
    Press Down Until Match Text    Continue    color=${FW_SELECTED_COLOR}
    Keys Combo    Return
