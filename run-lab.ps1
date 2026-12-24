# Build and open the battle lab at http://localhost:8090
# Needs JDK 21, Maven, Node 22.12 or newer. ASCII only: Windows PowerShell 5 misreads UTF-8 scripts.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

function Run($exe) {
    & $exe @args
    if ($LASTEXITCODE -ne 0) { throw "$exe failed with exit code $LASTEXITCODE" }
}

if (-not (Test-Path client/node_modules)) { Run npm.cmd --prefix client ci }
Run npm.cmd --prefix client run build
Run mvn.cmd -q -B -DskipTests package

$java = if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin/java.exe' } else { 'java' }
Start-Process 'http://localhost:8090'
Run $java -cp 'battle-core/target/classes;battle-lab/target/classes' com.heroidle.lab.LabServer
