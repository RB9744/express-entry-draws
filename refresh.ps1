$ErrorActionPreference='Stop'
$raw=(curl -fsSL --max-time 60 https://www.canada.ca/content/dam/ircc/documents/json/ee_rounds_123_en.json) -join "`n"
if($raw -is [byte[]]){$raw=[Text.Encoding]::UTF8.GetString($raw)}
$r=($raw|ConvertFrom-Json).rounds
$p='data/express-entry-draws'
$old=Get-Content "$p.json" -Raw|ConvertFrom-Json
$ids=@{}
$new=foreach($x in $r){
$id=$x.drawNumber
if(!$id -or $ids.ContainsKey($id)){throw "Invalid ID $id"}
$ids[$id]=$true
if($id -in $old.draw_number){continue}
if(!$x.drawName -or !$x.drawDate -or $x.drawSize -notmatch '^[0-9,]+$' -or $x.drawCRS -notmatch '^\d+$'){throw "Check $id"}
[ordered]@{draw_number="$id";draw_date=$x.drawDate;draw_name=$x.drawName;invitations=[int]($x.drawSize -replace ',','');crs_cutoff=[int]$x.drawCRS;tie_break_rule=$x.drawCutOff;distribution_as_of=$x.drawDistributionAsOn} | ForEach-Object {[pscustomobject]$_}
}
foreach($o in $old){if(!$ids.ContainsKey($o.draw_number)){throw 'Incomplete feed'}}
if(!$new){return}
$a=@($new)+$old | Sort-Object draw_date -Descending -Stable
ConvertTo-Json -InputObject $a -Depth 5 | Set-Content "$p.json"
$a|Export-Csv "$p.csv" -NoTypeInformation
$raw|Set-Content data/ircc_rounds_raw.json
$d=([datetime]$a[0].draw_date).ToString('d MMMM yyyy',[cultureinfo]::InvariantCulture)
(Get-Content README.md -Raw) -replace '\d+ rounds as of \d+ \w+ \d+',"$($a.Count) rounds as of $d" | Set-Content README.md -NoNewline
