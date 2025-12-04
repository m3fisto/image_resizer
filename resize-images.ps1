# Image Resizer Script
# This script finds all JPG/JPEG files in the current directory and resizes them to 50% with lower quality

Add-Type -AssemblyName System.Drawing

# Get the directory where the script is located
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Write-Host "Processing images in: $scriptPath" -ForegroundColor Cyan

# Find all JPG and JPEG files
$imageFiles = Get-ChildItem -Path $scriptPath -Filter *.jpg -File
$imageFiles += Get-ChildItem -Path $scriptPath -Filter *.jpeg -File

if ($imageFiles.Count -eq 0) {
    Write-Host "No JPG/JPEG files found in this directory." -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit
}

Write-Host "Found $($imageFiles.Count) image(s) to process." -ForegroundColor Green
Write-Host ""

$processedCount = 0
$errorCount = 0

foreach ($file in $imageFiles) {
    try {
        Write-Host "Processing: $($file.Name)" -ForegroundColor White
        
        # Load the original image
        $originalImage = [System.Drawing.Image]::FromFile($file.FullName)
        
        # Calculate new dimensions (50% of original)
        $newWidth = [int]($originalImage.Width * 0.5)
        $newHeight = [int]($originalImage.Height * 0.5)
        
        # Create a new bitmap with the new dimensions
        $resizedImage = New-Object System.Drawing.Bitmap($newWidth, $newHeight)
        
        # Create graphics object for high-quality resizing
        $graphics = [System.Drawing.Graphics]::FromImage($resizedImage)
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        
        # Draw the resized image
        $graphics.DrawImage($originalImage, 0, 0, $newWidth, $newHeight)
        
        # Dispose of graphics object
        $graphics.Dispose()
        
        # Save with lower quality (JPEG quality ~60-70%)
        $encoder = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
        $encoderParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
        $encoderParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, 65L)
        
        # Create temporary file
        $tempFile = "$($file.FullName).tmp"
        
        # Save the resized image to temp file
        $resizedImage.Save($tempFile, $encoder, $encoderParams)
        
        # Dispose of images
        $originalImage.Dispose()
        $resizedImage.Dispose()
        
        # Replace original file with resized version
        Remove-Item $file.FullName -Force
        Move-Item $tempFile $file.FullName -Force
        
        $processedCount++
        Write-Host "  SUCCESS - Resized to ${newWidth}x${newHeight}" -ForegroundColor Green
        
    } catch {
        Write-Host "  ERROR - Error processing $($file.Name): $($_.Exception.Message)" -ForegroundColor Red
        $errorCount++
        
        # Clean up on error
        if ($originalImage) { $originalImage.Dispose() }
        if ($resizedImage) { $resizedImage.Dispose() }
        if ($graphics) { $graphics.Dispose() }
        if (Test-Path "$($file.FullName).tmp") {
            Remove-Item "$($file.FullName).tmp" -Force
        }
    }
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Processing complete!" -ForegroundColor Green
Write-Host "Successfully processed: $processedCount" -ForegroundColor Green
if ($errorCount -gt 0) {
    Write-Host "Errors encountered: $errorCount" -ForegroundColor Red
}
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Read-Host "Press Enter to exit"
