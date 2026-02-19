# Fix Firebase Functions Deployment Permission Error

## Error
```
Access to bucket gcf-sources-663149426259-us-central1 denied. 
You must grant Storage Object Viewer permission to 663149426259-compute@developer.gserviceaccount.com
```

## Solution

You need to grant the Compute Engine service account permission to access the Cloud Storage bucket used by Firebase Functions.

### Option 1: Using Google Cloud Console (Recommended)

1. **Go to Google Cloud Console IAM & Admin**:
   - Visit: https://console.cloud.google.com/iam-admin/iam?project=locals-club
   - Or navigate: Google Cloud Console → IAM & Admin → IAM

2. **Find the Compute Engine Service Account**:
   - Look for: `663149426259-compute@developer.gserviceaccount.com`
   - This is the default Compute Engine service account

3. **Grant Storage Object Viewer Role**:
   - Click the ✏️ (Edit) button next to the service account
   - Click "ADD ANOTHER ROLE"
   - Select: **Storage Object Viewer** (roles/storage.objectViewer)
   - Click "SAVE"

4. **Alternative: Grant via Storage Bucket**:
   - Go to: https://console.cloud.google.com/storage/browser?project=locals-club
   - Find the bucket: `gcf-sources-663149426259-us-central1`
   - Click on the bucket
   - Go to "PERMISSIONS" tab
   - Click "GRANT ACCESS"
   - Add principal: `663149426259-compute@developer.gserviceaccount.com`
   - Role: **Storage Object Viewer**
   - Click "SAVE"

### Option 2: Using gcloud CLI (if installed)

```bash
# Set the project
gcloud config set project locals-club

# Grant Storage Object Viewer role to Compute Engine service account
gcloud projects add-iam-policy-binding locals-club \
  --member="serviceAccount:663149426259-compute@developer.gserviceaccount.com" \
  --role="roles/storage.objectViewer"
```

### Option 3: Using Firebase Console

1. Go to Firebase Console: https://console.firebase.google.com/project/locals-club
2. Navigate to: Project Settings → Service Accounts
3. Under "Cloud Functions service account", ensure it has proper permissions
4. You may need to enable Cloud Functions API if not already enabled

## After Fixing Permissions

Wait a few minutes for permissions to propagate, then try deploying again:

```bash
cd functions
firebase deploy --only functions
```

## Additional Notes

- The bucket `gcf-sources-663149426259-us-central1` is automatically created by Firebase for storing function source code
- This is a one-time setup issue
- The Compute Engine service account is created automatically when you enable Cloud Functions

## If Issues Persist

1. **Enable Required APIs**:
   - Cloud Functions API
   - Cloud Build API
   - Artifact Registry API
   - Cloud Storage API

2. **Check Firebase Project Permissions**:
   - Ensure you have Owner or Editor role on the Firebase project
   - The account `admin@hellionstudios.com` should have proper permissions

3. **Verify Service Account**:
   - The service account `663149426259-compute@developer.gserviceaccount.com` should exist
   - If it doesn't, enable Compute Engine API first












