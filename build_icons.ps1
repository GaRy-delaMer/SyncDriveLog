Add-Type -AssemblyName System.Drawing

# BUILD Icones - SyncDriveLog (Custom Apps Loader + UI interne via app.json)

$Base       = $PSScriptRoot
$ConfigPath = Join-Path $Base "app.json"
$AssetsDir  = Join-Path $Base "assets"
$UiDir      = Join-Path $Base "SyncDriveLog\files\app\assets"

if (-not (Test-Path $ConfigPath)) { throw "Fichier app.json introuvable : $ConfigPath" }
New-Item -ItemType Directory -Path $AssetsDir, $UiDir -Force | Out-Null

$null = Get-Content -Path $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function New-RgbaCanvas([int]$w, [int]$h) {
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    return @{ Bmp = $bmp; G = $g }
}

function Save-RgbaCanvas($c, [string]$OutPath) {
    $c.Bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $c.G.Dispose()
    $c.Bmp.Dispose()
}

function Draw-SyncDriveLogAppIcon([string]$OutPath, [bool]$Pressed) {
    $c = New-RgbaCanvas 128 128
    $g = $c.G

    $bgTop     = if ($Pressed) { [System.Drawing.Color]::FromArgb(255, 16, 46, 78) }    else { [System.Drawing.Color]::FromArgb(255, 22, 60, 102) }
    $bgBot     = if ($Pressed) { [System.Drawing.Color]::FromArgb(255, 8, 22, 38) }     else { [System.Drawing.Color]::FromArgb(255, 10, 26, 46) }
    $borderCol = if ($Pressed) { [System.Drawing.Color]::FromArgb(255, 115, 205, 255) } else { [System.Drawing.Color]::FromArgb(255, 46, 155, 255) }
    $strokeCol = if ($Pressed) { [System.Drawing.Color]::FromArgb(255, 210, 232, 250) } else { [System.Drawing.Color]::White }
    $accCol    = if ($Pressed) { [System.Drawing.Color]::FromArgb(255, 235, 160, 32) }  else { [System.Drawing.Color]::FromArgb(255, 243, 176, 44) }
    $greenCol  = if ($Pressed) { [System.Drawing.Color]::FromArgb(255, 38, 175, 96) }   else { [System.Drawing.Color]::FromArgb(255, 46, 204, 113) }

    # Badge MY20 sombre bleu Ford (identique a SyncFiles)
    $bgRect  = [System.Drawing.RectangleF]::new(6, 6, 116, 116)
    $bgPath  = New-RoundedRectPath 6 6 116 116 24
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($bgRect, $bgTop, $bgBot, [float]90)
    $g.FillPath($bgBrush, $bgPath)
    $pBorder = New-Object System.Drawing.Pen($borderCol, 3.0)
    $g.DrawPath($pBorder, $bgPath)
    $bgBrush.Dispose(); $pBorder.Dispose(); $bgPath.Dispose()

    $pMain = New-Object System.Drawing.Pen($strokeCol, 4.0)
    $pMain.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pMain.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round
    $pMain.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round

    $pBlue = New-Object System.Drawing.Pen($borderCol, 3.4)
    $pBlue.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pBlue.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round

    # Carnet de bord (reliure a gauche + pages arrondies)
    $bookPath = New-RoundedRectPath 26 24 64 78 9
    $g.DrawPath($pMain, $bookPath)
    $bookPath.Dispose()

    # Reliure spirale / tranche verticale
    $g.DrawLine($pBlue, 39, 25, 39, 101)
    $bRing = New-Object System.Drawing.SolidBrush($borderCol)
    $g.FillRectangle($bRing, 21, 37, 10, 4)
    $g.FillRectangle($bRing, 21, 53, 10, 4)
    $g.FillRectangle($bRing, 21, 69, 10, 4)
    $g.FillRectangle($bRing, 21, 85, 10, 4)
    $bRing.Dispose()

    # Lignes de suivi dans le carnet
    $g.DrawLine($pBlue, 48, 40, 80, 40)
    $g.DrawLine($pBlue, 48, 53, 74, 53)
    $g.DrawLine($pBlue, 48, 66, 65, 66)

    # Badge compteur vitesse / route en bas a droite
    $bMask = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(248, 12, 30, 52))
    $g.FillEllipse($bMask, 62, 60, 44, 44)
    $bMask.Dispose()

    $pGauge = New-Object System.Drawing.Pen($accCol, 4.2)
    $pGauge.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pGauge.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawArc($pGauge, 66, 64, 36, 36, 135, 270)

    # Aiguille du compteur + point central vert
    $pNeedle = New-Object System.Drawing.Pen($strokeCol, 3.6)
    $pNeedle.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pNeedle.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawLine($pNeedle, 84, 82, 95, 71)
    $bCenter = New-Object System.Drawing.SolidBrush($greenCol)
    $g.FillEllipse($bCenter, 80, 78, 8, 8)
    $bCenter.Dispose()

    $pNeedle.Dispose(); $pGauge.Dispose(); $pBlue.Dispose(); $pMain.Dispose()
    Save-RgbaCanvas $c $OutPath
}

$ActivePath  = Join-Path $AssetsDir "Icon_active.png"
$PressedPath = Join-Path $AssetsDir "Icon_activepressed.png"

Draw-SyncDriveLogAppIcon $ActivePath  $false
Draw-SyncDriveLogAppIcon $PressedPath $true

# --- Icones UI internes 36x36 (barre verticale & cartes) ---

$colWhite = [System.Drawing.Color]::FromArgb(255, 240, 246, 255)
$colBlue  = [System.Drawing.Color]::FromArgb(255, 46, 155, 255)
$colAmber = [System.Drawing.Color]::FromArgb(255, 243, 176, 44)
$colGreen = [System.Drawing.Color]::FromArgb(255, 46, 204, 113)

# 1. nav_board.png (Tableau de bord / compteur)
$c = New-RgbaCanvas 36 36; $g = $c.G
$pW = New-Object System.Drawing.Pen($colWhite, 2.8)
$pW.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $pW.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$pA = New-Object System.Drawing.Pen($colAmber, 2.8)
$pA.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $pA.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawArc($pW, 5, 6, 26, 26, 145, 250)
$g.DrawLine($pA, 18, 20, 26, 12)
$bC = New-Object System.Drawing.SolidBrush($colBlue)
$g.FillEllipse($bC, 15, 17, 6, 6)
$pW.Dispose(); $pA.Dispose(); $bC.Dispose()
Save-RgbaCanvas $c (Join-Path $UiDir "nav_board.png")

# 2. nav_fuel.png (Pompe carburant)
$c = New-RgbaCanvas 36 36; $g = $c.G
$pW = New-Object System.Drawing.Pen($colWhite, 2.4)
$pW.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $pW.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$bB = New-Object System.Drawing.SolidBrush($colBlue)
$body = New-RoundedRectPath 7 6 15 24 3
$g.DrawPath($pW, $body); $body.Dispose()
$win = New-RoundedRectPath 10 9 9 7 1.5
$g.FillPath($bB, $win); $win.Dispose()
$g.DrawLine($pW, 5, 30, 24, 30)
$g.DrawLine($pW, 22, 13, 27, 13)
$g.DrawLine($pW, 27, 13, 27, 25)
$g.DrawArc($pW, 22, 22, 5, 6, 0, 180)
$pW.Dispose(); $bB.Dispose()
Save-RgbaCanvas $c (Join-Path $UiDir "nav_fuel.png")

# 3. nav_trips.png (Trajet / epingle + route)
$c = New-RgbaCanvas 36 36; $g = $c.G
$pW = New-Object System.Drawing.Pen($colWhite, 2.6)
$pW.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $pW.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$pB = New-Object System.Drawing.Pen($colBlue, 2.6)
$pB.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $pB.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawBezier($pW, 8, 28, 8, 18, 27, 20, 27, 10)
$bG = New-Object System.Drawing.SolidBrush($colGreen)
$bA = New-Object System.Drawing.SolidBrush($colAmber)
$g.FillEllipse($bG, 5, 24, 7, 7)
$g.FillEllipse($bA, 23, 6, 8, 8)
$g.DrawEllipse($pB, 23, 6, 8, 8)
$pW.Dispose(); $pB.Dispose(); $bG.Dispose(); $bA.Dispose()
Save-RgbaCanvas $c (Join-Path $UiDir "nav_trips.png")

# 4. nav_maint.png (Cle d'entretien)
$c = New-RgbaCanvas 36 36; $g = $c.G
$pW = New-Object System.Drawing.Pen($colWhite, 3.0)
$pW.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $pW.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawLine($pW, 9, 27, 21, 15)
$g.DrawArc($pW, 18, 6, 11, 11, 45, 260)
$bB = New-Object System.Drawing.SolidBrush($colAmber)
$g.FillEllipse($bB, 6, 24, 6, 6)
$pW.Dispose(); $bB.Dispose()
Save-RgbaCanvas $c (Join-Path $UiDir "nav_maint.png")

# 5. nav_tools.png (Reglages / Outils & USB)
$c = New-RgbaCanvas 36 36; $g = $c.G
$pW = New-Object System.Drawing.Pen($colWhite, 2.6)
$pW.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$pB = New-Object System.Drawing.Pen($colBlue, 2.6)
$pB.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawLine($pW, 7, 11, 29, 11)
$g.DrawLine($pW, 7, 18, 29, 18)
$g.DrawLine($pW, 7, 25, 29, 25)
$bW = New-Object System.Drawing.SolidBrush($colBlue)
$bA = New-Object System.Drawing.SolidBrush($colAmber)
$g.FillEllipse($bW, 11, 8, 6, 6)
$g.FillEllipse($bA, 20, 15, 6, 6)
$g.FillEllipse($bW, 13, 22, 6, 6)
$pW.Dispose(); $pB.Dispose(); $bW.Dispose(); $bA.Dispose()
Save-RgbaCanvas $c (Join-Path $UiDir "nav_tools.png")

# 6. toll.png (Peage / Pont)
$c = New-RgbaCanvas 36 36; $g = $c.G
$pW = New-Object System.Drawing.Pen($colWhite, 2.4)
$pA = New-Object System.Drawing.Pen($colAmber, 2.4)
$pW.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $pA.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawLine($pW, 4, 24, 32, 24)
$g.DrawLine($pA, 11, 10, 11, 24)
$g.DrawLine($pA, 25, 10, 25, 24)
$g.DrawLine($pW, 4, 22, 11, 11)
$g.DrawLine($pW, 11, 11, 18, 21)
$g.DrawLine($pW, 18, 21, 25, 11)
$g.DrawLine($pW, 25, 11, 32, 22)
$pW.Dispose(); $pA.Dispose()
Save-RgbaCanvas $c (Join-Path $UiDir "toll.png")

# 7. usb.png
$c = New-RgbaCanvas 36 36; $g = $c.G
$bCap = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 210, 224, 238))
$bUsb = New-Object System.Drawing.SolidBrush($colBlue)
$g.FillRectangle($bCap, 12, 4, 12, 8)
$pUsb = New-RoundedRectPath 9 11 18 20 4
$g.FillPath($bUsb, $pUsb)
$bCap.Dispose(); $bUsb.Dispose(); $pUsb.Dispose()
Save-RgbaCanvas $c (Join-Path $UiDir "usb.png")

# 8. nav_stats.png (Graphique barres)
$c = New-RgbaCanvas 36 36; $g = $c.G
$bW = New-Object System.Drawing.SolidBrush($colWhite)
$bB = New-Object System.Drawing.SolidBrush($colBlue)
$bA = New-Object System.Drawing.SolidBrush($colAmber)
$bG = New-Object System.Drawing.SolidBrush($colGreen)
$g.FillRectangle($bB, 6, 18, 5, 11)
$g.FillRectangle($bA, 13, 12, 5, 17)
$g.FillRectangle($bG, 20, 7, 5, 22)
$g.FillRectangle($bW, 27, 15, 5, 14)
$bW.Dispose(); $bB.Dispose(); $bA.Dispose(); $bG.Dispose()
Save-RgbaCanvas $c (Join-Path $UiDir "nav_stats.png")

Write-Host "Icones Custom Apps Loader & UI creees :" -ForegroundColor Green
Write-Host " - $ActivePath" -ForegroundColor Gray
Write-Host " - $PressedPath" -ForegroundColor Gray
Write-Host " - $UiDir\*.png" -ForegroundColor Gray
