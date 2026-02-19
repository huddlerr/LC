# Firebase Functions Deployment Troubleshooting

## Current Status
- ✅ Syntax check passed
- ✅ Firebase Functions v5.1.1 installed
- ✅ Node.js 20 configured
- ❌ Build failing in Cloud Build

## Build Error
The build is failing in Google Cloud Build with "Build error details not available". This usually indicates:

1. **Permission Issues** - Check Cloud Build service account permissions
2. **API Not Enabled** - Ensure all required APIs are enabled
3. **Billing** - Verify billing is enabled for the project
4. **Build Configuration** - Check for issues in the build process

## How to Check Build Logs

1. **Visit the Cloud Build Logs**:
   - Go to: https://console.cloud.google.com/cloud-build/builds?project=663149426259
   - Look for the most recent failed builds
   - Check the build logs for specific error messages

2. **Common Build Errors**:

   **Error: "Permission denied"**
   - Solution: Grant Cloud Build Service Account proper permissions
   - Go to: IAM & Admin → IAM
   - Find: `663149426259@cloudbuild.gserviceaccount.com`
   - Add roles: Cloud Functions Admin, Service Account User

   **Error: "API not enabled"**
   - Solution: Enable required APIs
   - Cloud Functions API
   - Cloud Build API
   - Artifact Registry API
   - Cloud Storage API

   **Error: "Billing not enabled"**
   - Solution: Enable billing for the project
   - Go to: Billing → Link a billing account

## Testing Locally

Before deploying, test functions locally:

```bash
cd functions
npm run serve
```

This starts the Firebase emulator and you can test functions locally.

## Alternative: Deploy One Function at a Time

Try deploying functions one at a time to identify which one is causing issues:

```bash
# Deploy just one function
firebase deploy --only functions:sendNotification
```

## Check Function Configuration

Verify `firebase.json` is configured correctly:

```json
{
  "functions": {
    "source": "functions"
  }
}
```

## Verify Dependencies

Ensure all dependencies are installed:

```bash
cd functions
rm -rf node_modules
npm install
```

## Check for Environment Variables

If your functions use environment variables, make sure they're set:

```bash
firebase functions:config:get
```

## Common Fixes

1. **Clear and Reinstall Dependencies**:
   ```bash
   cd functions
   rm -rf node_modules package-lock.json
   npm install
   ```

2. **Check Node Version Compatibility**:
   - Firebase Functions v5 supports Node.js 18 and 20
   - Verify your local Node version matches

3. **Verify Firebase Project**:
   ```bash
   firebase projects:list
   firebase use locals-club
   ```

4. **Check Service Account Permissions**:
   - Cloud Build Service Account needs:
     - Cloud Functions Admin
     - Service Account User
     - Storage Object Admin (for source uploads)

## Next Steps

1. **Check Cloud Build Logs**: Visit the URLs provided in the error message
2. **Verify Permissions**: Ensure all service accounts have proper roles
3. **Test Locally**: Use `npm run serve` to test functions locally first
4. **Deploy Incrementally**: Try deploying one function at a time

## Getting More Help

If issues persist:
1. Check the actual build logs in Cloud Console
2. Verify all APIs are enabled
3. Ensure billing is enabled
4. Check service account permissions
5. Try deploying a minimal function first to test the setup











