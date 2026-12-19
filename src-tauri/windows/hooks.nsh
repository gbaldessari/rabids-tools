; Previous product names are the NSIS uninstall keys. A new product name
; would otherwise install beside them and leave their startup entries.

Var LegacyStartup

!macro StripQuotes outVar
  StrCpy $R6 ${outVar} 1
  ${If} $R6 == '"'
    StrCpy ${outVar} ${outVar} -1 1
  ${EndIf}
!macroend

!macro RemoveLegacyNsis ROOT PRODUCT ID
  ReadRegStr $R8 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\${PRODUCT}" "UninstallString"
  ReadRegStr $R9 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\${PRODUCT}" "InstallLocation"
  ${If} $R8 != ""
    !insertmacro StripQuotes $R9
    ${If} $R9 == ""
      ExecWait '$R8 /S' $R7
    ${Else}
      ExecWait '$R8 /S _?=$R9' $R7
    ${EndIf}
    ${If} $R7 != 0
      IfSilent legacy_nsis_abort_${ROOT}_${ID}
      MessageBox MB_ICONSTOP "Could not remove the previous ${PRODUCT} installation."
      legacy_nsis_abort_${ROOT}_${ID}:
      Abort
    ${EndIf}
    ; `_?=` makes the old uninstaller wait, and it then leaves uninstall.exe behind.
    ${If} $R9 != ""
      Delete "$R9\uninstall.exe"
      RMDir "$R9"
    ${EndIf}
    DeleteRegKey ${ROOT} "Software\Giacomo Baldessari\${PRODUCT}"
  ${EndIf}
!macroend

!macro RemoveLegacyMsi ROOT PRODUCT ID
  StrCpy $R5 0
  legacy_msi_loop_${ROOT}_${ID}:
    EnumRegKey $R4 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall" $R5
    StrCmp $R4 "" legacy_msi_done_${ROOT}_${ID}
    ReadRegStr $R3 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\$R4" "DisplayName"
    StrCmp $R3 "${PRODUCT}" 0 legacy_msi_next_${ROOT}_${ID}
    ReadRegStr $R3 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\$R4" "Publisher"
    StrCmp $R3 "Giacomo Baldessari" 0 legacy_msi_next_${ROOT}_${ID}
    ReadRegStr $R3 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\$R4" "UninstallString"
    StrCpy $R2 $R3 6
    ${If} $R2 == "MsiExe"
    ${OrIf} $R2 == "msiexe"
      ExecWait 'msiexec.exe /x $R4 /qn /norestart' $R7
      ${If} $R7 != 0
        IfSilent legacy_msi_abort_${ROOT}_${ID}
        MessageBox MB_ICONSTOP "Could not remove the previous ${PRODUCT} installation."
        legacy_msi_abort_${ROOT}_${ID}:
        Abort
      ${EndIf}
      StrCpy $R5 0
      Goto legacy_msi_loop_${ROOT}_${ID}
    ${EndIf}
  legacy_msi_next_${ROOT}_${ID}:
    IntOp $R5 $R5 + 1
    Goto legacy_msi_loop_${ROOT}_${ID}
  legacy_msi_done_${ROOT}_${ID}:
!macroend

!macro RememberStartup PRODUCT
  ReadRegStr $R8 HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "${PRODUCT}"
  ${If} $R8 != ""
    StrCpy $LegacyStartup $R8
  ${EndIf}
!macroend

!macro NSIS_HOOK_PREINSTALL
  StrCpy $LegacyStartup ""
  !insertmacro RememberStartup "R.A.B.I.D.S"
  !insertmacro RememberStartup "Rabids Tools"
  !insertmacro RemoveLegacyNsis HKCU "R.A.B.I.D.S" dots
  !insertmacro RemoveLegacyNsis HKLM "R.A.B.I.D.S" dots
  !insertmacro RemoveLegacyNsis HKCU "Rabids Tools" plain
  !insertmacro RemoveLegacyNsis HKLM "Rabids Tools" plain
  !insertmacro RemoveLegacyMsi HKCU "R.A.B.I.D.S" dots
  !insertmacro RemoveLegacyMsi HKLM "R.A.B.I.D.S" dots
  !insertmacro RemoveLegacyMsi HKCU "Rabids Tools" plain
  !insertmacro RemoveLegacyMsi HKLM "Rabids Tools" plain
!macroend

!macro NSIS_HOOK_POSTINSTALL
  ${If} $LegacyStartup != ""
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "R.A.B.I.D.S Tools" '"$INSTDIR\${MAINBINARYNAME}.exe"'
  ${EndIf}
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "R.A.B.I.D.S"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Rabids Tools"
!macroend

!macro NSIS_HOOK_POSTUNINSTALL
  ${If} $UpdateMode <> 1
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "R.A.B.I.D.S"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Rabids Tools"
  ${EndIf}
!macroend
