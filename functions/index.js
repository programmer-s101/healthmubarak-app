const functions = require('firebase-functions');
const admin = require('firebase-admin');
const axios = require('axios');
admin.initializeApp();

// Configuration for WhatsApp Meta API
const WHATSAPP_ACCESS_TOKEN = process.env.WHATSAPP_ACCESS_TOKEN || 'YOUR_ACCESS_TOKEN';
const WHATSAPP_PHONE_ID = process.env.WHATSAPP_PHONE_ID || 'YOUR_PHONE_ID';

/**
 * 1. Accumulate Subscriptions into Balances
 * Trigger: onCreate / onUpdate of SubscriptionEntry
 */
exports.onSubscriptionEntryLogged = functions.firestore
  .document('subscription_entries/{entryId}')
  .onWrite(async (change, context) => {
    // If deleted, we might need to refund, but for simplicity assuming only Add/Update
    const entry = change.after.data();
    if (!entry) return null;

    const previousEntry = change.before.data();
    
    // Fetch the item to know its price
    const itemSnapshot = await admin.firestore().collection('items').doc(entry.itemId).get();
    if (!itemSnapshot.exists) return null;
    const item = itemSnapshot.data();

    // Calculate cost delta (new cost - previous cost)
    const newCost = (entry.quantity / item.baseQuantity) * item.basePrice;
    const oldCost = previousEntry ? (previousEntry.quantity / item.baseQuantity) * item.basePrice : 0;
    const addedCost = newCost - oldCost;

    if (addedCost === 0) return null;

    // Deduct from User Balance
    const userRef = admin.firestore().collection('users').doc(entry.userId);
    return admin.firestore().runTransaction(async (t) => {
      const userDoc = await t.get(userRef);
      if (!userDoc.exists) throw new Error('User does not exist');
      
      const userData = userDoc.data();
      const newTotal = (userData.totalAmount || 0) + addedCost;
      const newBalance = (userData.balance || 0) - addedCost; // Balance decreases

      t.update(userRef, { totalAmount: newTotal, balance: newBalance });
    });
  });

/**
 * 2. Send Pending Bill via WhatsApp (Triggered by MailQueue)
 * Trigger: onCreate to mailQueue
 */
exports.processMailQueue = functions.firestore
  .document('mailQueue/{docId}')
  .onCreate(async (snap, context) => {
    const job = snap.data();
    
    if (job.type === 'pendingBill' && job.to) {
      const userDoc = await admin.firestore().collection('users').doc(job.to).get();
      if (!userDoc.exists) return snap.ref.update({ status: 'failed', error: 'User not found' });
      
      const user = userDoc.data();
      const message = `Hello ${user.name},\nYour total pending amount is ₹${Math.abs(user.balance).toFixed(0)}. Please clear the payment at the earliest.\n\nUPI: kghouse001@okicici\nPhone: 9346772962`;
      
      await sendWhatsApp(user.phone, message);
      return snap.ref.update({ status: 'sent', processedAt: admin.firestore.FieldValue.serverTimestamp() });
    }
    
    if (job.type === 'bulkPendingBill' && job.template) {
      // Fetch all users with negative balance
      const usersSnap = await admin.firestore().collection('users').where('balance', '<', 0).get();
      const promises = usersSnap.docs.map(async (doc) => {
        const user = doc.data();
        let msg = job.template.replace('[Customer Name]', user.name);
        msg = msg.replace('[Balance]', Math.abs(user.balance).toFixed(0));
        msg = msg.replace('[UPI ID]', 'kghouse001@okicici');
        msg = msg.replace('[Phone Number]', '9346772962');
        
        await sendWhatsApp(user.phone, msg);
      });
      
      await Promise.all(promises);
      return snap.ref.update({ status: 'sent', processedAt: admin.firestore.FieldValue.serverTimestamp(), count: promises.length });
    }
    
    return null;
  });

async function sendWhatsApp(phone, text) {
  // Format phone (remove + if any)
  const formattedPhone = phone.replace('+', '');
  
  try {
    await axios.post(
      `https://graph.facebook.com/v17.0/${WHATSAPP_PHONE_ID}/messages`,
      {
        messaging_product: 'whatsapp',
        to: formattedPhone,
        type: 'text',
        text: { body: text },
      },
      {
        headers: { Authorization: `Bearer ${WHATSAPP_ACCESS_TOKEN}` }
      }
    );
  } catch (error) {
    console.error('WhatsApp Error:', error.response ? error.response.data : error.message);
    throw error;
  }
}

/**
 * 3. Send Push Notifications when new item is available
 * Trigger: onWrite to Items
 */
exports.notifyNewItem = functions.firestore
  .document('items/{itemId}')
  .onWrite(async (change, context) => {
    const item = change.after.data();
    // If deleted or not visible, do nothing
    if (!item || !item.isVisible) return null;
    
    const before = change.before.data();
    // Only notify if it was newly created OR if it transitioned from invisible to visible
    if (before && before.isVisible) return null;

    const payload = {
      notification: {
        title: 'New Menu Item Added! 🥗',
        body: `${item.name} is now available for just ₹${item.basePrice}. Order now from HealthMubarak!`,
      },
      topic: 'all_users', 
    };

    try {
      await admin.messaging().sendToTopic('all_users', payload);
      console.log('Push notification sent for:', item.name);
    } catch (e) {
      console.error('FCM Error:', e);
    }
    return null;
  });

/**
 * 4. Automatic Weekly Balance Reminder
 * Trigger: Pub/Sub every Monday at 9AM
 */
exports.weeklyBalanceReminder = functions.pubsub
  .schedule('0 9 * * 1')
  .timeZone('Asia/Kolkata')
  .onRun(async (context) => {
    const db = admin.firestore();
    
    // Fetch users who owe money (balance < 0)
    const usersSnap = await db.collection('users').where('balance', '<', 0).get();
    console.log(`Sending weekly reminders to ${usersSnap.size} users.`);

    for (const doc of usersSnap.docs) {
       // Push to mailQueue so the existing processMailQueue handles WhatsApp logic
       await db.collection('mailQueue').add({
         to: doc.id,
         type: 'pendingBill',
         createdAt: admin.firestore.FieldValue.serverTimestamp()
       });
    }
    return null;
  });
