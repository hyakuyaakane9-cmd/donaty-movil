importScripts(
  'https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js',
);
importScripts(
  'https://www.gstatic.com/firebasejs/10.13.2/firebase-messaging-compat.js',
);

firebase.initializeApp({
  apiKey: 'AIzaSyBlSOIkY0PVk_fAF-8SRLAZD4021xmpUbo',
  authDomain: 'donaty-af72f.firebaseapp.com',
  projectId: 'donaty-af72f',
  storageBucket: 'donaty-af72f.firebasestorage.app',
  messagingSenderId: '540914366129',
  appId: '1:540914366129:web:5e15507378c0b92f289490',
  measurementId: 'G-92D8JSS11E',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const notification = payload.notification;
  if (!notification) return;

  self.registration.showNotification(notification.title || 'Donaty', {
    body: notification.body || '',
    data: payload.data || {},
  });
});
