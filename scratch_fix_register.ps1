$file = 'c:\Users\Administrator\Documents\GitHub\study_mate\lib\AuthScreens\RegisterScreen.dart'
$content = [System.IO.File]::ReadAllText($file)

# Replace the registration block (lines 91-114)
$old = @'
    UserCredential? cred;

    try {
      cred = await SupabaseAuthCompat.instance.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );

      final user = cred.user!;
      final name = _nameCtrl.text.trim();
      await user.updateDisplayName(name);

      await SupabaseDatabase.instance.ref('users/${user.uid}').set({
        'uid': user.uid,
        'name': name,
        'email': _emailCtrl.text.trim(),
        'role': isStudent ? 'student' : 'teacher',
        'department': _dept,
        if (isStudent) 'semester': _sem,
        if (isStudent) 'section': _section,
        if (!isStudent && _subjectCtrl.text.trim().isNotEmpty)
          'subject': _subjectCtrl.text.trim(),
        'createdAt': ServerValue.timestamp,
      });
'@

$new = @'
    UserCredential? cred;

    try {
      final name = _nameCtrl.text.trim();
      final role = isStudent ? 'student' : 'teacher';
      final semStr = _sem?.toString();

      // Pass metadata so the handle_new_user() trigger can populate the profile.
      cred = await SupabaseAuthCompat.instance.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
        data: {
          'name': name,
          'role': role,
          'department': _dept,
          if (isStudent && semStr != null) 'semester': semStr,
          if (isStudent) 'section': _section,
          if (!isStudent && _subjectCtrl.text.trim().isNotEmpty)
            'subject': _subjectCtrl.text.trim(),
        },
      );

      final user = cred.user!;
      await user.updateDisplayName(name);

      // Upsert the profile via the compat layer.
      // The compat layer sets payload['id'] = user.uid automatically.
      // Do NOT include a 'uid' key - the profiles table column is 'id'.
      await SupabaseDatabase.instance.ref('users/${user.uid}').set({
        'name': name,
        'email': _emailCtrl.text.trim(),
        'role': role,
        'department': _dept,
        if (isStudent && semStr != null) 'semester': semStr,
        if (isStudent) 'section': _section,
        if (!isStudent && _subjectCtrl.text.trim().isNotEmpty)
          'subject': _subjectCtrl.text.trim(),
        'createdAt': ServerValue.timestamp,
      });
'@

# Normalize line endings for matching
$contentN = $content -replace "`r`n", "`n"
$oldN = $old -replace "`r`n", "`n"
$newN = $new -replace "`r`n", "`n"

if ($contentN.Contains($oldN)) {
    $contentN = $contentN.Replace($oldN, $newN)
    # Write back with original CRLF
    $contentCRLF = $contentN -replace "(?<!\r)\n", "`r`n"
    [System.IO.File]::WriteAllText($file, $contentCRLF)
    Write-Host "SUCCESS: RegisterScreen.dart patched."
} else {
    Write-Host "ERROR: Could not find target block in RegisterScreen.dart"
    # Show a snippet around line 91-114 for debugging
    $lines = $content -split "`r?`n"
    for ($i = 88; $i -lt [Math]::Min(120, $lines.Count); $i++) {
        Write-Host "$($i+1): $($lines[$i])"
    }
}

