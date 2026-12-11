$ErrorActionPreference = 'Continue'
Write-Host 'Nexus: preparando o notebook...' -ForegroundColor Cyan
Get-NetConnectionProfile | ForEach-Object { Set-NetConnectionProfile -InterfaceIndex $_.InterfaceIndex -NetworkCategory Private -ErrorAction SilentlyContinue }
$c = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
if ($c.State -ne 'Installed') { Write-Host 'instalando o acesso remoto (1 a 3 min)...'; Add-WindowsCapability -Online -Name $c.Name | Out-Null }
Set-Service sshd -StartupType Automatic
Start-Service sshd
New-NetFirewallRule -Name nexus-ssh -DisplayName 'Nexus SSH' -Direction Inbound -Protocol TCP -LocalPort 22 -RemoteAddress LocalSubnet,100.64.0.0/10 -Action Allow -ErrorAction SilentlyContinue | Out-Null
$k = 'C:\ProgramData\ssh\administrators_authorized_keys'
@(
 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDBRihpuQsi5VHaiofO9q2nJ9BPHN4OvtQMNbjXbvTCJ nexus-nb',
 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGPkXfFKwNi3bdPFujw4bUkJ6GM2yt8/CxDYiPP7NuZf nexus@Lucas'
) | Set-Content -Path $k -Encoding ascii
icacls $k /inheritance:r /grant '*S-1-5-32-544:F' /grant '*S-1-5-18:F' | Out-Null
New-ItemProperty -Path 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -Value 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -PropertyType String -Force | Out-Null
powercfg /change standby-timeout-ac 0
powercfg /change hibernate-timeout-ac 0
$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like '192.168.*' } | Select-Object -First 1).IPAddress
$s = Get-Service sshd
Write-Host ''
Write-Host "PRONTO ($ip, acesso $($s.Status)). Deixa o notebook ligado que a Nexus faz o resto." -ForegroundColor Green
