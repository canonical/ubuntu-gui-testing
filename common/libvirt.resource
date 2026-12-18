*** Settings ***
Documentation       Defaults and skip guard for tests that require a libvirt VM.


*** Variables ***
${LIBVIRT_DOMAIN}       ${None}
${LIBVIRT_URI}          qemu:///session


*** Keywords ***
Require Libvirt VM
    [Documentation]    Skip when the run is not backed by a libvirt VM.
    Skip If    not $LIBVIRT_DOMAIN    Requires a libvirt VM.
