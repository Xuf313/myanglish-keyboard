param([switch]$Add, [switch]$Remove)

$ErrorActionPreference = 'Stop'
$tip = '0455:{981AADD3-D744-4F6D-8797-46A7C4E689DE}{BC39FCE3-8CD4-4E1D-8CA3-E55A2E44737D}'
$marker = 'HKCU:\Software\Myanglish'
$list = Get-WinUserLanguageList
$burmese = $list | Where-Object { $_.LanguageTag -eq 'my' -or $_.LanguageTag -like 'my-*' } | Select-Object -First 1

if ($Add) {
    if (-not $burmese) {
        $list.Add('my')
        $burmese = $list | Where-Object { $_.LanguageTag -eq 'my' -or $_.LanguageTag -like 'my-*' } | Select-Object -First 1
        $burmese.InputMethodTips.Clear()
        New-Item -Path $marker -Force | Out-Null
        Set-ItemProperty -Path $marker -Name AddedLanguage -Value 1 -Type DWord
    }
    if (-not ($burmese.InputMethodTips -contains $tip)) { $burmese.InputMethodTips.Add($tip) }
    Set-WinUserLanguageList $list -Force
}

if ($Remove) {
    if ($burmese) {
        [void]$burmese.InputMethodTips.Remove($tip)
        $added = (Get-ItemProperty -Path $marker -Name AddedLanguage -ErrorAction SilentlyContinue).AddedLanguage -eq 1
        if ($added -or $burmese.InputMethodTips.Count -eq 0) { [void]$list.Remove($burmese) }
        Set-WinUserLanguageList $list -Force
    }
    Remove-Item -Path $marker -Recurse -ErrorAction SilentlyContinue
}
