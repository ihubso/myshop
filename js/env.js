async function uploadToCloudinary(file, options = {}) {
    if (!file) throw new Error('No file provided');

    const sessionToken = localStorage.getItem('sessionToken');
    if (!sessionToken) throw new Error('No session found. Please log in.');

    // Get the fingerprint safely
    let deviceFingerprint = '';
    try {
        if (typeof getDeviceFingerprint === 'function') {
            deviceFingerprint = await getDeviceFingerprint();
        }
    } catch (e) {
        console.warn('Fingerprint generation failed:', e);
    }

    // 1. Send the file to your Edge Function
    const formData = new FormData();
    formData.append('file', file);
    formData.append('sessionToken', sessionToken);
    formData.append('deviceFingerprint', deviceFingerprint);
    formData.append('folder', options.folderIntent || 'uploads');

    const response = await fetch(
        `${window.ENV.MYSHOPSUPABASE_URL}/functions/v1/cloudinary-sign`,
        {
            method: 'POST',
            headers: {
                // 🚨 DO NOT set Content-Type header. The browser sets it automatically for FormData.
                'Authorization': `Bearer ${window.ENV.MYSHOPSUPABASE_ANON_KEY}`,
            },
            body: formData,
        }
    );

    const result = await response.json();

    if (!response.ok) {
        throw new Error(result.error || 'Upload failed');
    }

    return {
        url: result.url,
        publicId: result.publicId,
        width: result.width,
        height: result.height,
        format: result.format,
        bytes: result.bytes,
    };
}

// Keep this unchanged
async function uploadMultipleImages(files) {
    const uploadPromises = Array.from(files).map(file => uploadToCloudinary(file));
    const results = await Promise.all(uploadPromises);
    return results.map(r => r.url); 
}