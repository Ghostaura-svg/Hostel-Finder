<?php
declare(strict_types=1);

final class ImageUpload
{
    private const MAX_BYTES = 5_242_880; // 5 MB
    private const MAX_DOC_BYTES = 8_388_608; // 8 MB
    private const ALLOWED_MIME = [
        'image/jpeg' => 'jpg',
        'image/png'  => 'png',
        'image/webp' => 'webp',
    ];
    private const ALLOWED_DOC_MIME = [
        'image/jpeg'      => 'jpg',
        'image/png'       => 'png',
        'image/webp'      => 'webp',
        'application/pdf' => 'pdf',
    ];

    /**
     * Validates, re-encodes (strips EXIF metadata + resizes max 1600px), and saves image.
     * Returns relative path e.g. 'uploads/hostels/u_abc123.jpg'.
     */
    public static function saveHostelImage(array $file): string
    {
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            Response::error('Image upload failed.', 422, ['image' => ['Please select a valid image file.']]);
        }
        if (($file['size'] ?? 0) <= 0 || ($file['size'] ?? 0) > self::MAX_BYTES) {
            Response::error('Image exceeds maximum size of 5 MB.', 422, ['image' => ['Image must be under 5 MB.']]);
        }

        $tmp = $file['tmp_name'];
        $finfo = new finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmp) ?: '';
        if (!isset(self::ALLOWED_MIME[$mime])) {
            Response::error('Unsupported image type. Use JPG, PNG, or WebP.', 422, ['image' => ['Only JPG, PNG, and WebP images are allowed.']]);
        }

        $dir = dirname(__DIR__) . '/uploads/hostels';
        if (!is_dir($dir)) {
            mkdir($dir, 0755, true);
        }

        $filename = 'u_' . bin2hex(random_bytes(12)) . '.jpg';
        $dest = $dir . '/' . $filename;

        // Re-encode with GD when available to strip metadata & cap dimensions at 1600px
        if (function_exists('imagecreatetruecolor')) {
            $src = match ($mime) {
                'image/jpeg' => @imagecreatefromjpeg($tmp),
                'image/png'  => @imagecreatefrompng($tmp),
                'image/webp' => function_exists('imagecreatefromwebp') ? @imagecreatefromwebp($tmp) : false,
                default      => false,
            };
            if ($src) {
                $src = self::autoOrientImage($src, $tmp, $mime);
                $w = imagesx($src);
                $h = imagesy($src);
                $maxW = 1600;
                if ($w > $maxW) {
                    $newW = $maxW;
                    $newH = (int)round($h * ($maxW / $w));
                } else {
                    $newW = $w;
                    $newH = $h;
                }
                $canvas = imagecreatetruecolor($newW, $newH);
                $white = imagecolorallocate($canvas, 255, 255, 255);
                imagefill($canvas, 0, 0, $white);
                imagecopyresampled($canvas, $src, 0, 0, 0, 0, $newW, $newH, $w, $h);
                imagejpeg($canvas, $dest, 82);
                imagedestroy($canvas);
                imagedestroy($src);
                return 'uploads/hostels/' . $filename;
            }
        }

        // Fallback if GD unavailable: keep validated extension
        $ext = self::ALLOWED_MIME[$mime];
        $filename = 'u_' . bin2hex(random_bytes(12)) . '.' . $ext;
        $dest = $dir . '/' . $filename;
        if (!move_uploaded_file($tmp, $dest)) {
            Response::error('Could not save uploaded image.', 500);
        }
        return 'uploads/hostels/' . $filename;
    }

    /**
     * Validates and stores sensitive verification documents (CNIC / hostel ownership docs)
     * in a private non-public directory blocked by .htaccess (`storage/documents/{bucket}`).
     * Accepts JPG, PNG, WebP, or PDF up to 8 MB.
     *
     * @return array{path: string, mime: string}
     */
    public static function savePrivateDocument(array $file, string $bucket, string $fieldKey = 'document'): array
    {
        if (!in_array($bucket, ['cnic', 'hostel_docs'], true)) {
            Response::error('Invalid document bucket.', 400);
        }
        $err = $file['error'] ?? UPLOAD_ERR_NO_FILE;
        if ($err !== UPLOAD_ERR_OK) {
            $msg = ($err === UPLOAD_ERR_INI_SIZE || $err === UPLOAD_ERR_FORM_SIZE)
                ? 'Document exceeds maximum size of 8 MB.'
                : 'Please upload a valid document photo or PDF.';
            Response::error($msg, 422, [$fieldKey => [$msg]]);
        }
        $size = (int)($file['size'] ?? 0);
        if ($size <= 0 || $size > self::MAX_DOC_BYTES) {
            Response::error('Document must be under 8 MB.', 422, [$fieldKey => ['Document must be under 8 MB.']]);
        }

        $tmp = (string)$file['tmp_name'];
        $finfo = new finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmp) ?: '';
        if (!isset(self::ALLOWED_DOC_MIME[$mime])) {
            Response::error('Unsupported file type. Upload a JPG, PNG, WebP image or PDF.', 422, [
                $fieldKey => ['Only JPG, PNG, WebP images or PDF files are allowed.'],
            ]);
        }

        $storageRoot = dirname(__DIR__) . '/storage';
        $dir = $storageRoot . '/documents/' . $bucket;
        if (!is_dir($dir)) {
            mkdir($dir, 0750, true);
        }
        $htFile = $storageRoot . '/.htaccess';
        if (!is_file($htFile)) {
            @file_put_contents($htFile, "Require all denied\nDeny from all\n");
        }

        if ($mime === 'application/pdf') {
            $fh = @fopen($tmp, 'rb');
            $head = $fh ? (string)fread($fh, 5) : '';
            if ($fh) {
                fclose($fh);
            }
            if ($head !== '%PDF-') {
                Response::error('Invalid PDF file.', 422, [$fieldKey => ['Uploaded PDF file appears corrupted.']]);
            }
            $filename = 'd_' . bin2hex(random_bytes(16)) . '.pdf';
            $dest = $dir . '/' . $filename;
            if (!move_uploaded_file($tmp, $dest)) {
                Response::error('Could not save uploaded document.', 500);
            }
            @chmod($dest, 0640);
            return ['path' => 'storage/documents/' . $bucket . '/' . $filename, 'mime' => 'application/pdf'];
        }

        // Image: re-encode via GD to strip EXIF metadata & preserve crisp readable text (max 1800px)
        if (function_exists('imagecreatetruecolor')) {
            $src = match ($mime) {
                'image/jpeg' => @imagecreatefromjpeg($tmp),
                'image/png'  => @imagecreatefrompng($tmp),
                'image/webp' => function_exists('imagecreatefromwebp') ? @imagecreatefromwebp($tmp) : false,
                default      => false,
            };
            if ($src) {
                $src = self::autoOrientImage($src, $tmp, $mime);
                $w = imagesx($src);
                $h = imagesy($src);
                $maxW = 1800;
                if ($w > $maxW) {
                    $newW = $maxW;
                    $newH = (int)round($h * ($maxW / $w));
                } else {
                    $newW = $w;
                    $newH = $h;
                }
                $canvas = imagecreatetruecolor($newW, $newH);
                $white = imagecolorallocate($canvas, 255, 255, 255);
                imagefill($canvas, 0, 0, $white);
                imagecopyresampled($canvas, $src, 0, 0, 0, 0, $newW, $newH, $w, $h);
                $filename = 'd_' . bin2hex(random_bytes(16)) . '.jpg';
                $dest = $dir . '/' . $filename;
                imagejpeg($canvas, $dest, 85);
                imagedestroy($canvas);
                imagedestroy($src);
                @chmod($dest, 0640);
                return ['path' => 'storage/documents/' . $bucket . '/' . $filename, 'mime' => 'image/jpeg'];
            }
        }

        $ext = self::ALLOWED_DOC_MIME[$mime];
        $filename = 'd_' . bin2hex(random_bytes(16)) . '.' . $ext;
        $dest = $dir . '/' . $filename;
        if (!move_uploaded_file($tmp, $dest)) {
            Response::error('Could not save uploaded document.', 500);
        }
        @chmod($dest, 0640);
        return ['path' => 'storage/documents/' . $bucket . '/' . $filename, 'mime' => $mime];
    }

    public static function streamPrivateDocument(?string $relPath, string $mimeHint = ''): never
    {
        if (!$relPath || !str_starts_with($relPath, 'storage/documents/') || str_contains($relPath, '..')) {
            Response::error('Document not found.', 404);
        }
        $full = dirname(__DIR__) . '/' . ltrim($relPath, '/');
        if (!is_file($full) || !is_readable($full)) {
            Response::error('Document file is unavailable.', 404);
        }
        $mime = $mimeHint;
        if ($mime === '' || !isset(self::ALLOWED_DOC_MIME[$mime])) {
            $finfo = new finfo(FILEINFO_MIME_TYPE);
            $mime = $finfo->file($full) ?: 'application/octet-stream';
        }
        $ext = self::ALLOWED_DOC_MIME[$mime] ?? 'bin';
        $safeName = 'hostel-finder-doc.' . $ext;
        header('Content-Type: ' . $mime);
        header('Content-Disposition: inline; filename="' . $safeName . '"');
        header('Content-Length: ' . filesize($full));
        header('X-Content-Type-Options: nosniff');
        header('Cache-Control: private, no-store, max-age=0');
        header('Pragma: no-cache');
        readfile($full);
        exit;
    }

    public static function deletePrivateDocument(?string $relPath): void
    {
        if (!$relPath || !str_starts_with($relPath, 'storage/documents/') || str_contains($relPath, '..')) {
            return;
        }
        $full = dirname(__DIR__) . '/' . ltrim($relPath, '/');
        if (is_file($full)) {
            @unlink($full);
        }
    }

    private static function autoOrientImage($src, string $tmp, string $mime)
    {
        if ($mime !== 'image/jpeg' || !function_exists('exif_read_data') || !function_exists('imagerotate')) {
            return $src;
        }
        $exif = @exif_read_data($tmp);
        if (!is_array($exif) || empty($exif['Orientation'])) {
            return $src;
        }
        $angle = match ((int)$exif['Orientation']) {
            3 => 180,
            6 => -90,
            8 => 90,
            default => 0,
        };
        if ($angle === 0) {
            return $src;
        }
        $rotated = @imagerotate($src, $angle, 0);
        if ($rotated) {
            imagedestroy($src);
            return $rotated;
        }
        return $src;
    }
}
