# PCB Calculator - Network Accessibility Setup

## How to Run on Network

Your Flutter PCB Calculator app is now configured to run as a web server accessible to all network users via any browser (Chrome, Edge, Firefox, Safari, etc.).

### Quick Start

**On Server Machine:**
1. Double-click `START_SERVER.bat` in the project root
2. The script will:
   - Build the Flutter web app (release mode)
   - Start a web server on port 8001
   - Display your network IP address

**On Client Machines (Any network user):**
1. Open any browser (Chrome, Edge, Firefox, Safari, etc.)
2. Enter the server URL shown in the console:
   - Example: `http://192.168.1.100:8001`
3. The PCB Calculator app will load and work normally

### Alternative Methods

**PowerShell (if you prefer):**
```powershell
cd c:\Users\Vidya\Desktop\pcb_app
.\serve_web.ps1
```

**Manual Build & Serve:**
```bash
flutter build web --release
python -m http.server 8001 --bind 0.0.0.0 -d build/web
```

### Network Requirements

- Server machine and client machines must be on the same network (LAN/WiFi)
- Ensure Windows Firewall allows port 8001:
  - If prompted, click "Allow access"
  - Or manually add rule in Windows Defender Firewall

### Finding Your Server IP

The `START_SERVER.bat` script automatically displays your IP. You can also find it manually:

**Windows Command Prompt:**
```
ipconfig
```
Look for "IPv4 Address" (e.g., 192.168.x.x or 10.x.x.x)

### Features

✅ Works on all modern browsers (Chrome, Edge, Firefox, Safari)
✅ No installation needed on client machines
✅ Responsive design works on desktop and tablets
✅ Fast - uses release build for production performance
✅ Simple - Python built-in web server (no dependencies)

### Troubleshooting

**"Python not found":**
- Install Python from https://www.python.org/downloads/
- Make sure to check "Add Python to PATH" during installation

**"Flutter not found":**
- Install Flutter from https://docs.flutter.dev/get-started/install
- Add Flutter to your system PATH

**Can't access from other machines:**
1. Verify both machines are on the same network
2. Check Windows Firewall - allow port 8001
3. Verify the IP address shown in console is correct
4. Try `http://localhost:8001` first on the server machine to test

**Port 8001 already in use:**
- Edit `START_SERVER.bat` or `serve_web.ps1`
- Change `8001` to another port (e.g., `8002`, `8080`)

### Build Settings

- Uses **--release** flag for optimal performance
- Optimizes for production use
- Minifies assets and code
- Suitable for network distribution

### Security Note

This setup is suitable for local network use. For internet deployment:
- Use HTTPS with proper certificates
- Add authentication/login system
- Deploy to cloud platforms (Firebase, Heroku, AWS, etc.)

---

**Questions?** Check the Flutter web documentation:
https://docs.flutter.dev/platform-integration/web
