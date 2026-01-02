
$os = Get-CimInstance Win32_OperatingSystem
if ($os.ProductType -ne 1) { return }


$LimitHours = 72
$IntervalMs = 120000   # 2 dakika

$LogoPath    = "C:\Share\logo.png"
$EventSource = "72HoursReboot"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Get-UptimeHours {
    $os = Get-CimInstance Win32_OperatingSystem
    $uptime = (Get-Date) - $os.LastBootUpTime
    return [math]::Round($uptime.TotalHours, 1)
}

function Write-UptimeEvent {
    param([int]$Id, [string]$Message)

    if (-not [System.Diagnostics.EventLog]::SourceExists($EventSource)) {
        New-EventLog -LogName Application -Source $EventSource -ErrorAction SilentlyContinue
    }
    Write-EventLog -LogName Application -Source $EventSource -EventId $Id `
        -EntryType Information -Message $Message -ErrorAction SilentlyContinue
}

function Center-Form {
    param([System.Windows.Forms.Form]$Form)


    $screen = [System.Windows.Forms.Screen]::FromControl($Form)
    $wa = $screen.WorkingArea

    $x = [int]($wa.Left + ($wa.Width  - $Form.Width)  / 2)
    $y = [int]($wa.Top  + ($wa.Height - $Form.Height) / 2)

    $Form.StartPosition = "Manual"
    $Form.Location = New-Object System.Drawing.Point($x, $y)
}


$u0 = Get-UptimeHours
if ($u0 -lt $LimitHours) { return }


$form                 = New-Object System.Windows.Forms.Form
$form.Text            = "Yeniden Baslatma Uyarisi"
$form.Size            = New-Object System.Drawing.Size(580, 260)
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox     = $false
$form.MinimizeBox     = $false
$form.TopMost         = $true
$form.Font            = New-Object System.Drawing.Font("Segoe UI", 10)


$form.Add_FormClosing({
    param($sender, $e)

    if ($e.CloseReason -eq [System.Windows.Forms.CloseReason]::UserClosing) {
        $e.Cancel = $true
        $sender.Hide()
    }
})

$leftOffset = 20


if (Test-Path $LogoPath) {
    $image               = [System.Drawing.Image]::FromFile($LogoPath)
    $pictureBox          = New-Object System.Windows.Forms.PictureBox
    $pictureBox.Image    = $image
    $pictureBox.SizeMode = "Zoom"
    $pictureBox.Location = New-Object System.Drawing.Point(20, 20)
    $pictureBox.Size     = New-Object System.Drawing.Size(100, 100)  # 100x100 istedin
    $form.Controls.Add($pictureBox)
    $leftOffset = 140
}


$label1          = New-Object System.Windows.Forms.Label
$label1.AutoSize = $true
$label1.Location = New-Object System.Drawing.Point($leftOffset, 30)
$label1.Font     = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($label1)


$label2          = New-Object System.Windows.Forms.Label
$label2.Location = New-Object System.Drawing.Point($leftOffset, 65)
$label2.Size     = New-Object System.Drawing.Size(420, 80)
$label2.Text     = "Guvenlik ve performans guncellemelerini almak ve bilgisayarinizin saglikli calismasini saglamak icin lutfen bilgisayarinizi yeniden baslatin.
$form.Controls.Add($label2)


$restartButton          = New-Object System.Windows.Forms.Button
$restartButton.Text     = "Simdi Yeniden Baslat"
$restartButton.Width    = 170
$restartButton.Height   = 35
$restartButton.Location = New-Object System.Drawing.Point(260, 155)

$laterButton            = New-Object System.Windows.Forms.Button
$laterButton.Text       = "Sonra Hatirlat"
$laterButton.Width      = 130
$laterButton.Height     = 35
$laterButton.Location   = New-Object System.Drawing.Point(440, 155)

$form.Controls.Add($restartButton)
$form.Controls.Add($laterButton)

$restartButton.Add_Click({
    $u = Get-UptimeHours
    Write-UptimeEvent -Id 1001 -Message "Kullanici 'Simdi Yeniden Baslat' secenegini tikladi. Uptime: $u saat."
    Restart-Computer -Force
})

$laterButton.Add_Click({
    $u = Get-UptimeHours
    Write-UptimeEvent -Id 1002 -Message "Kullanici 'Sonra Hatirlat' secenegini tikladi. Uptime: $u saat."
    $form.Hide()
})


$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = $IntervalMs

$timer.Add_Tick({
    $u = Get-UptimeHours

  
    if ($u -lt $LimitHours) {
        $timer.Stop()
        $form.Close()
        return
    }

    $label1.Text = "Bilgisayariniz $u saattir acik."

   
    Center-Form -Form $form

    if (-not $form.Visible) {
        Write-UptimeEvent -Id 1000 -Message "Uptime uyarisi tekrar gosterildi. Uptime: $u saat."
        $form.Show()
    }

    $form.WindowState = "Normal"
    $form.BringToFront()
    $form.Activate()
})


$label1.Text = "Bilgisayariniz $u0 saattir acik."
Write-UptimeEvent -Id 1000 -Message "Uptime uyarisi gosterildi. Uptime: $u0 saat."

Center-Form -Form $form
$form.Show()
$timer.Start()


[System.Windows.Forms.Application]::Run($form)
