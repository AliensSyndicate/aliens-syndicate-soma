const {initializeApp} = require('firebase-admin/app');

initializeApp();

// Connections: search by code/QR, follow requests, followers and the mutual
// `connections/{pair}` documents that groups read. See connections.js.
exports.connections = require('./connections').connections;
exports.onUserWritten = require('./user_codes').onUserWritten;
