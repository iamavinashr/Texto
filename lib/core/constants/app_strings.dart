/// Application-wide string constants.
///
/// Centralizes all user-facing strings for easy localization.
class AppStrings {
  AppStrings._();

  // App Info
  static const String appName = 'TEXTO';
  static const String appTagline =
      'Transforming Environmental eXperiences into Textual Output';
  static const String appVersion = '1.0.0';

  // Navigation
  static const String home = 'Home';
  static const String settings = 'Settings';
  static const String ocrReader = 'OCR Reader';
  static const String liveCaptions = 'Live Captions';
  static const String detection = 'Detection';
  static const String soundAlerts = 'Sound Alerts';
  static const String sos = 'SOS';

  // Onboarding
  static const String onboardingTitle1 = 'Welcome to TEXTO';
  static const String onboardingDesc1 =
      'An accessibility app designed to help you perceive and understand your environment.';
  static const String onboardingTitle2 = 'Privacy First';
  static const String onboardingDesc2 =
      'All processing happens on your device. Your data never leaves your phone without explicit consent.';
  static const String onboardingTitle3 = 'Powerful Features';
  static const String onboardingDesc3 =
      'Read text aloud, see live captions, detect objects, get sound alerts, and send emergency messages.';
  static const String getStarted = 'Get Started';
  static const String skip = 'Skip';
  static const String next = 'Next';

  // Permissions
  static const String permissionCamera = 'Camera';
  static const String permissionCameraRationale =
      'TEXTO needs camera access to read text from signs, documents, and detect objects around you.';
  static const String permissionMicrophone = 'Microphone';
  static const String permissionMicrophoneRationale =
      'TEXTO needs microphone access to provide live captions and detect important sounds.';
  static const String permissionLocation = 'Location';
  static const String permissionLocationRationale =
      'TEXTO needs location access to include your position in emergency SOS messages.';
  static const String permissionStorage = 'Storage';
  static const String permissionStorageRationale =
      'TEXTO needs storage access to save transcripts and captured images.';
  static const String grantPermission = 'Grant Permission';
  static const String permissionDenied = 'Permission Denied';
  static const String openSettings = 'Open Settings';

  // OCR Reader
  static const String captureText = 'Capture Text';
  static const String readAloud = 'Read Aloud';
  static const String stopReading = 'Stop Reading';
  static const String copyText = 'Copy Text';
  static const String shareText = 'Share Text';
  static const String noTextDetected =
      'No text detected. Try adjusting the camera angle.';
  static const String processing = 'Processing...';
  static const String textCopied = 'Text copied to clipboard';
  static const String voiceSettings = 'Voice Settings';
  static const String speechRate = 'Speech Rate';
  static const String speechPitch = 'Speech Pitch';

  // Live Captions
  static const String startListening = 'Start Listening';
  static const String stopListening = 'Stop Listening';
  static const String listening = 'Listening...';
  static const String saveTranscript = 'Save Transcript';
  static const String clearTranscript = 'Clear Transcript';
  static const String transcriptSaved = 'Transcript saved';
  static const String noTranscript = 'No transcript available';

  // Detection
  static const String startDetection = 'Start Detection';
  static const String stopDetection = 'Stop Detection';
  static const String showOverlay = 'Show Overlay';
  static const String hideOverlay = 'Hide Overlay';
  static const String enableAudioCues = 'Enable Audio Cues';
  static const String objectDetected = 'Object detected';
  static const String personDetected = 'Person detected';

  // Sound Alerts
  static const String enableSoundAlerts = 'Enable Sound Alerts';
  static const String disableSoundAlerts = 'Disable Sound Alerts';
  static const String soundAlertSettings = 'Sound Alert Settings';
  static const String alarmDetected = 'Alarm detected!';
  static const String doorbellDetected = 'Doorbell detected!';
  static const String babyCryDetected = 'Baby crying detected!';
  static const String hornDetected = 'Traffic horn detected!';

  // SOS
  static const String emergencyContacts = 'Emergency Contacts';
  static const String addContact = 'Add Contact';
  static const String editContact = 'Edit Contact';
  static const String deleteContact = 'Delete Contact';
  static const String sosMessage = 'SOS Message';
  static const String sendSOS = 'Send SOS';
  static const String sosConfirmation = 'Are you sure you want to send an SOS?';
  static const String sosSent = 'SOS message sent';
  static const String sosFailed = 'Failed to send SOS message';
  static const String includeLocation = 'Include Location';
  static const String includeImage = 'Include Last Image';
  static const String maxContactsReached = 'Maximum 5 contacts allowed';

  // Settings
  static const String accessibility = 'Accessibility';
  static const String highContrastMode = 'High Contrast Mode';
  static const String largeTextMode = 'Large Text Mode';
  static const String simplifiedMode = 'Simplified Mode';
  static const String darkMode = 'Dark Mode';
  static const String privacy = 'Privacy';
  static const String autoDeleteHistory = 'Auto-Delete History';
  static const String deleteAfterDays = 'Delete after (days)';
  static const String cloudProcessing = 'Cloud Processing';
  static const String cloudProcessingDesc =
      'Enable cloud-based processing for improved accuracy';
  static const String privacyPolicy = 'Privacy Policy';
  static const String about = 'About';
  static const String version = 'Version';
  static const String licenses = 'Open Source Licenses';
  static const String advanced = 'Advanced';
  static const String wakeWord = 'Wake Word Activation';
  static const String wakeWordDesc =
      'Say "Hey TEXTO" to activate (experimental)';
  static const String exportLogs = 'Export Debug Logs';
  static const String clearData = 'Clear All Data';
  static const String clearDataConfirm =
      'This will delete all saved data. Are you sure?';

  // General
  static const String loading = 'Loading...';
  static const String error = 'Error';
  static const String retry = 'Retry';
  static const String cancel = 'Cancel';
  static const String confirm = 'Confirm';
  static const String save = 'Save';
  static const String delete = 'Delete';
  static const String edit = 'Edit';
  static const String done = 'Done';
  static const String ok = 'OK';
  static const String yes = 'Yes';
  static const String no = 'No';
}
