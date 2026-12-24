# Retorna argumentos do Godot sem abrir nem ativar uma janela.
param(
    [ValidateRange(1, 16384)][int]$Largura = 1280,
    [ValidateRange(1, 16384)][int]$Altura = 720
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$monitor = [System.Windows.Forms.Screen]::AllScreens |
    Where-Object { -not $_.Primary } |
    Select-Object -First 1
if (-not $monitor) {
    throw 'Sem monitor secundário. Use --headless.'
}
$area = $monitor.WorkingArea
if ($area.Width -lt $Largura + 16 -or $area.Height -lt $Altura + 64) {
    throw 'A prévia não cabe na área útil do segundo monitor. Reduza a resolução.'
}
$x = $area.Left + [math]::Floor(($area.Width - $Largura) / 2)
$y = $area.Top + [math]::Floor(($area.Height - $Altura) / 2)
'--windowed', '--resolution', "${Largura}x${Altura}", '--position', "$x,$y"
