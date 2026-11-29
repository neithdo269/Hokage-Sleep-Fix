@echo off
echo ====================================================================
echo  Restoring and Re-enabling Intel Management Engine Interface...
echo ====================================================================
powershell.exe -NoProfile -Command "Start-Process powershell.exe -ArgumentList '-NoProfile -Command \"Get-PnpDevice -FriendlyName ''*Intel*Management*Engine*'' | Enable-PnpDevice -Confirm:\$false; Write-Host ''[OK] Intel Management Engine Re-enabled!''; Start-Sleep 2\"' -Verb RunAs"
