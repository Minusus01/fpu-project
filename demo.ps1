param(
    [string]$A,
    [string]$B,
    [ValidateSet('ADD', 'SUB', 'MUL', 'DIV')]
    [string]$Operation
)

$ErrorActionPreference = 'Stop'
$culture = [Globalization.CultureInfo]::InvariantCulture
$numberStyle = [Globalization.NumberStyles]::Float
$opcodes = @{ ADD = 0; SUB = 1; MUL = 2; DIV = 3 }

if (-not $PSBoundParameters.ContainsKey('A')) { $A = Read-Host 'Operand A' }
if (-not $PSBoundParameters.ContainsKey('B')) { $B = Read-Host 'Operand B' }
if (-not $Operation) { $Operation = (Read-Host 'Operation (ADD, SUB, MUL, DIV)').Trim().ToUpperInvariant() }
if (-not $opcodes.ContainsKey($Operation)) { throw 'Choose ADD, SUB, MUL or DIV.' }

[single]$left = 0
[single]$right = 0
if (-not [single]::TryParse($A, $numberStyle, $culture, [ref]$left) -or
    -not [single]::TryParse($B, $numberStyle, $culture, [ref]$right)) {
    throw 'Enter a binary32 number using a decimal point, for example 4.0.'
}
$leftBits = [BitConverter]::ToUInt32([BitConverter]::GetBytes($left), 0)
$rightBits = [BitConverter]::ToUInt32([BitConverter]::GetBytes($right), 0)

Push-Location $PSScriptRoot
try {
    New-Item -ItemType Directory -Force build | Out-Null
    $compiled = Join-Path 'build' ('tb_demo_' + [Guid]::NewGuid().ToString('N') + '.vvp')
    & iverilog -g2001 -I rtl -s tb_demo -o $compiled rtl/fpu_top.v tb/tb_demo.v
    $compileExit = $LASTEXITCODE
    # Some Windows Icarus builds report an access violation after writing the VVP file.
    if ($compileExit -ne 0 -and ($compileExit -ne -1073741819 -or !(Test-Path -LiteralPath $compiled))) {
        throw "Compile failed with exit code $compileExit."
    }
    $output = & vvp $compiled ('+A={0:X8}' -f $leftBits) ('+B={0:X8}' -f $rightBits) ('+OP={0}' -f $opcodes[$Operation])
    if ($LASTEXITCODE -ne 0) { throw "Simulation failed with exit code $LASTEXITCODE." }

    $output | Write-Output
    $resultLine = $output | Where-Object { $_ -match '^RESULT=[0-9a-fA-F]{8} FLAGS=[01]{6}$' }
    if (!$resultLine) { throw 'The simulator did not return a known result and flags.' }
    $resultBits = [Convert]::ToUInt32($resultLine.Substring(7, 8), 16)
    $result = [BitConverter]::ToSingle([BitConverter]::GetBytes($resultBits), 0)
    Write-Output ('FP32 result: {0}' -f $result.ToString('R', $culture))
    Write-Output 'Flag order: NaN, Inf, Zero, Overflow, Underflow, Inexact'
}
finally {
    if ($compiled -and (Test-Path -LiteralPath $compiled)) { Remove-Item -LiteralPath $compiled }
    Pop-Location
}

