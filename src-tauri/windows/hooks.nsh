; The previous product name is the NSIS uninstall key. A new product name
; would otherwise install beside R.A.B.I.D.S and leave its startup entry.

Var LegacyStartup

!macro StripQuotes outVar
  StrCpy $R6 ${outVar} 1
  ${If} $R6 == '"'
    StrCpy ${outVar} ${outVar} -1 1
  ${EndIf}
!macroend

!macro RemoveLegacyNsis ROOT
  ReadRegStr $R8 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\R.A.B.I.D.S" "UninstallString"
  ReadRegStr $R9 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\R.A.B.I.D.S" "InstallLocation"
  ${If} $R8 != ""
    !insertmacro StripQuotes $R9
    ${If} $R9 == ""
      ExecWait '$R8 /S' $R7
    ${Else}
      ExecWait '$R8 /S _?=$R9' $R7
    ${EndIf}
    ${If} $R7 != 0
      IfSilent legacy_nsis_abort_${ROOT}
      MessageBox MB_ICONSTOP "Could not remove the previous R.A.B.I.D.S installation."
      legacy_nsis_abort_${ROOT}:
      Abort
    ${EndIf}
    ; `_?=` makes the old uninstaller wait, and it then leaves uninstall.exe behind.
    ${If} $R9 != ""
      Delete "$R9\uninstall.exe"
      RMDir "$R9"
    ${EndIf}
    DeleteRegKey ${ROOT} "Software\Giacomo Baldessari\R.A.B.I.D.S"
  ${EndIf}
!macroend

!macro RemoveLegacyMsi ROOT
  StrCpy $R5 0
  legacy_msi_loop_${ROOT}:
    EnumRegKey $R4 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall" $R5
    StrCmp $R4 "" legacy_msi_done_${ROOT}
    ReadRegStr $R3 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\$R4" "DisplayName"
    StrCmp $R3 "R.A.B.I.D.S" 0 legacy_msi_next_${ROOT}
    ReadRegStr $R3 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\$R4" "Publisher"
    StrCmp $R3 "Giacomo Baldessari" 0 legacy_msi_next_${ROOT}
    ReadRegStr $R3 ${ROOT} "Software\Microsoft\Windows\CurrentVersion\Uninstall\$R4" "UninstallString"
    StrCpy $R2 $R3 6
    ${If} $R2 == "MsiExe"
    ${OrIf} $R2 == "msiexe"
      ExecWait 'msiexec.exe /x $R4 /qn /norestart' $R7
      ${If} $R7 != 0
        IfSilent legacy_msi_abort_${ROOT}
        MessageBox MB_ICONSTOP "Could not remove the previous R.A.B.I.D.S installation."
        legacy_msi_abort_${ROOT}:
        Abort
      ${EndIf}
      StrCpy $R5 0
      Goto legacy_msi_loop_${ROOT}
    ${EndIf}
  legacy_msi_next_${ROOT}:
    IntOp $R5 $R5 + 1
    Goto legacy_msi_loop_${ROOT}
  legacy_msi_done_${ROOT}:
!macroend

!macro NSIS_HOOK_PREINSTALL
  ReadRegStr $LegacyStartup HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "R.A.B.I.D.S"
  !insertmacro RemoveLegacyNsis HKCU
  !insertmacro RemoveLegacyNsis HKLM
  !insertmacro RemoveLegacyMsi HKCU
  !insertmacro RemoveLegacyMsi HKLM
!macroend

!macro NSIS_HOOK_POSTINSTALL
  ${If} $LegacyStartup != ""
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Rabids Tools" '"$INSTDIR\${MAINBINARYNAME}.exe"'
  ${EndIf}
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "R.A.B.I.D.S"
!macroend

!macro NSIS_HOOK_POSTUNINSTALL
  ${If} $UpdateMode <> 1
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "R.A.B.I.D.S"
  ${EndIf}
!macroend
