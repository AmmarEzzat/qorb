importScripts("https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: 'AIzaSyDDhSzFjkyjMYNf5VF3FZ5He6w7JO3ZCLI',
  appId: '1:870037780195:web:1ad20f8d30b0dbce2d77d6',
  messagingSenderId: '870037780195',
  projectId: 'shafy-7ed42',
  authDomain: 'shafy-7ed42.firebaseapp.com',
  storageBucket: 'shafy-7ed42.firebasestorage.app',
});

const messaging = firebase.messaging();
