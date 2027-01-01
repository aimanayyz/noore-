/// STUN & TURN servers for WebRTC audio/video calls.
/// Optimized for strict university Wi-Fi, corporate firewalls, and mobile data networks.
const List<Map<String, dynamic>> kIceServers = [
  {
    'urls': [
      'stun:stun.l.google.com:19302',
      'stun:stun1.l.google.com:19302',
      'stun:stun2.l.google.com:19302',
      'stun:stun3.l.google.com:19302',
      'stun:stun4.l.google.com:19302',
      'stun:global.stun.twilio.com:3478',
      'stun:stun.services.mozilla.com:3478',
      'stun:stun.nextcloud.com:443',
    ],
  },
  {
    'urls': [
      'turns:openrelay.metered.ca:443',
      'turns:openrelay.metered.ca:443?transport=tcp',
      'turn:openrelay.metered.ca:443?transport=tcp',
      'turn:openrelay.metered.ca:80?transport=tcp',
      'turn:openrelay.metered.ca:80',
      'turn:openrelay.metered.ca:3478',
    ],
    'username': 'openrelay',
    'credential': 'openrelay',
  },
];