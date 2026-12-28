// ========================================
// SERVICE WORKER - FAST & MINIMAL
// ========================================

// 🔥 CRITICAL FIX: Import the engagement logic directly into this scope!
// This merges them into ONE Service Worker, preventing conflicts.
const DEBUG = self.location.hostname === 'localhost';

const debugLog = (...args) => {
    if (DEBUG) console.log(...args);
};

const debugWarn = (...args) => {
    if (DEBUG) console.warn(...args);
};

importScripts('engagement-worker.js');

const APP_VERSION = 'v7.8.899'+ Date.now(); 
const CACHE_NAME = `stockapp-v${APP_VERSION}`;
debugLog(`🚀 Fast SW v${APP_VERSION} loading...`);

// ========================================
// INSTALL - FAST + SKIP WAITING
// ========================================
self.addEventListener('install', event => {
    debugLog(`📦 Installing SW ${APP_VERSION}`);

    // 🚀 Force activation as soon as install finishes
    self.skipWaiting();

    const PRECACHE_URLS = [
        '/',
        '/shop/',
        '/manifest.json',
        '/image/logo.jpg',
        '/image/200.png',
        '/styles/bundle.css',
        '/js/bundle.js'
    ];

    event.waitUntil(
        caches.open(CACHE_NAME).then(async (cache) => {
            debugLog('📦 Caching critical assets...');
            for (const url of PRECACHE_URLS) {
                try {
                    await cache.add(url);
                } catch (err) {
                    console.warn(`⚠️ Failed to cache ${url}:`, err.message);
                }
            }
            debugLog('✅ Install complete');
        })
    );
});

// ========================================
// ACTIVATE - CLEAN OLD CACHES + CLAIM + NOTIFY
// ========================================
self.addEventListener('activate', event => {
    debugLog(`⚡ Activating SW ${APP_VERSION}`);
    event.waitUntil(
        caches.keys()
            .then(keys => {
                const oldCaches = keys.filter(key => key !== CACHE_NAME);
                debugLog(`🗑️ Deleting ${oldCaches.length} old caches:`, oldCaches);
                return Promise.all(oldCaches.map(key => caches.delete(key)));
            })
            .then(() => self.clients.claim())
            .then(() => {
                // 🆕 Tell every open tab: "a new version is ready"
                return self.clients.matchAll({ type: 'window' }).then(clients => {
                    clients.forEach(client => {
                        client.postMessage({
                            type: 'SW_UPDATED',
                            version: APP_VERSION,
                        });
                    });
                });
            })
            .then(() => debugLog('✅ Activation complete'))
    );
});
// ========================================
// FETCH - SIMPLE CACHE-FIRST
// ========================================
self.addEventListener('fetch', event => {
    const request = event.request;
    if (request.method !== 'GET') return;
    
    const url = new URL(request.url);
    if (url.origin !== self.location.origin) return;
    if (url.pathname.includes('/api/')) return;
    if (url.hostname.includes('supabase.co')) return;
    
    if (!url.pathname.startsWith('/shop/') && !url.pathname.startsWith('/js/')) {
        return;
    }
    
    event.respondWith(
        caches.match(request)
            .then(cached => {
                if (cached) return cached;
                
                return fetch(request)
                    .then(response => {
                        if (!response || !response.ok) return response;
                        const copy = response.clone();
                        caches.open(CACHE_NAME)
                            .then(cache => cache.put(request, copy))
                            .catch(() => {});
                        return response;
                    })
                    .catch(() => {
                        return new Response('Offline - Please check your connection', {
                            status: 503,
                            statusText: 'Service Unavailable'
                        });
                    });
            })
    );
});

// ========================================
// PUSH NOTIFICATIONS
// ========================================
self.addEventListener('push', event => {
    debugLog('📨 Push received');
    let payload = { title: 'StockApp', body: 'Update available', data: {} };
    
    if (event.data) {
        try {
            payload = event.data.json();
        } catch {
            payload.body = event.data.text();
        }
    }
    
    const data = payload.data || {};
    event.waitUntil(
        self.registration.showNotification(payload.title || 'StockApp', {
            body: payload.body || 'Check your inventory!',
            icon: '/image/logo.jpg',
            badge: '/image/200.png',
            vibrate: [200, 100, 200],
            data: { ...data, url: data.url || '/shop/?from=notification&skip=main' }
        })
    );
});

// ========================================
// NOTIFICATION CLICK (NO RELOAD FOR OPEN APP)
// ========================================
self.addEventListener('notificationclick', event => {
    debugLog('🔔 Notification clicked');
    event.notification.close();

    const data = event.notification.data || {};
    const notificationId = data.notificationId || data.id || data.notification_id || null;
    const notificationType = data.notificationType || data.type || data.notification_type || '';
    const url = data.url || '/shop/?from=notification&skip=main';

    event.waitUntil(
        self.clients.matchAll({ type: 'window', includeUncontrolled: true })
            .then(clients => {
                const existing = clients.find(client => client.url.startsWith(self.location.origin));

                if (existing) {
                    existing.postMessage({
                        type: 'NOTIFICATION_CLICKED',
                        notificationData: {
                            ...data,
                            notificationId,
                            notificationType
                        }
                    });
                    return existing.focus();
                }

                return self.clients.openWindow(url);
            })
    );
});

// ========================================
// MESSAGE HANDLER - DIRECT CALLS (NO FORWARDING NEEDED)
// ========================================
self.addEventListener('message', async function(event) {
    const data = event.data;
    if (!data) return;

    // engagement-worker.js owns engagement messages in this worker scope.
    if (data.type !== 'SYNC_SESSION_DATA') {
        return;
    }

    await handleEngagementMessage(data);
});

// ========================================
// FALLBACK ENGAGEMENT HANDLER
// ========================================
async function handleEngagementMessage(data) {
    try {
        const db = await openEngagementDB(); // This function is now available from engagement-worker.js!
        
        switch(data.type) {
            case 'UPDATE_LANGUAGE':
                const tx = db.transaction(['engagements'], 'readwrite');
                const store = tx.objectStore('engagements');
                store.put({ id: 'userLanguage', language: data.language });
                debugLog('🌐 Language updated in SW:', data.language);
                break;
                
            case 'UPDATE_ACTIVITY':
                const atx = db.transaction(['activity'], 'readwrite');
                const astore = atx.objectStore('activity');
                astore.put({ id: 'lastActivity', timestamp: Date.now() });
                break;
                
            case 'UPDATE_STOCK':
                const stx = db.transaction(['stock'], 'readwrite');
                const sstore = stx.objectStore('stock');
                await sstore.clear();
                if (data.items) {
                    data.items.forEach(item => sstore.put(item));
                }
                debugLog('📦 Stock updated in SW:', data.items?.length || 0, 'items');
                break;
                
            case 'INIT_ENGAGEMENT_SYSTEM':
                debugLog('🚀 Initializing engagement system');
                setTimeout(() => {
                    if (typeof checkAndSendEngagements === 'function') {
                        checkAndSendEngagements();
                    }
                }, 5000);
                break;
                
            case 'SYNC_SESSION_DATA':
                debugLog('🔄 Processing comprehensive session sync...');
                const payload = data.payload || {};
                
                // Process and save SALES data
                if (payload.sales && Array.isArray(payload.sales) && payload.sales.length > 0) {
                    const salesTx = db.transaction(['sales'], 'readwrite');
                    const salesStore = salesTx.objectStore('sales');
                    payload.sales.forEach(sale => {
                        const id = sale.key || `sale_${Date.now()}`;
                        salesStore.put({
                            id: id,
                            data: sale.parsed || sale.value,
                            rawValue: sale.value,
                            timestamp: sale.timestamp || Date.now()
                        });
                    });
                    debugLog(`💰 Saved ${payload.sales.length} sales records to IndexedDB`);
                }
                
                // Process and save STOCK data
                if (payload.stock && Array.isArray(payload.stock) && payload.stock.length > 0) {
                    const stockTx = db.transaction(['stock'], 'readwrite');
                    const stockStore = stockTx.objectStore('stock');
                    payload.stock.forEach(stock => {
                        const id = stock.key || `stock_${Date.now()}`;
                        stockStore.put({
                            id: id,
                            data: stock.parsed || stock.value,
                            rawValue: stock.value,
                            timestamp: stock.timestamp || Date.now()
                        });
                    });
                    debugLog(`📦 Saved ${payload.stock.length} stock records to IndexedDB`);
                }
                
                // Process and save CREDIT data
                if (payload.credits && Array.isArray(payload.credits) && payload.credits.length > 0) {
                    const creditTx = db.transaction(['credits'], 'readwrite');
                    const creditStore = creditTx.objectStore('credits');
                    payload.credits.forEach(credit => {
                        const id = credit.key || `credit_${Date.now()}`;
                        creditStore.put({
                            id: id,
                            data: credit.parsed || credit.value,
                            rawValue: credit.value,
                            timestamp: credit.timestamp || Date.now(),
                            type: credit.type || 'general'
                        });
                    });
                    debugLog(`💳 Saved ${payload.credits.length} credit records to IndexedDB`);
                }
                
                // Process and save REMINDER data
                if (payload.reminders && Array.isArray(payload.reminders) && payload.reminders.length > 0) {
                    const reminderTx = db.transaction(['reminders'], 'readwrite');
                    const reminderStore = reminderTx.objectStore('reminders');
                    payload.reminders.forEach(reminder => {
                        const id = reminder.key || `reminder_${Date.now()}`;
                        reminderStore.put({
                            id: id,
                            data: reminder.parsed || reminder.value,
                            rawValue: reminder.value,
                            timestamp: reminder.timestamp || Date.now(),
                            dueDate: reminder.dueDate || Date.now()
                        });
                    });
                    debugLog(`🔔 Saved ${payload.reminders.length} reminder records to IndexedDB`);
                }
                
                // Process and save USER DATA
                if (payload.userData && typeof payload.userData === 'object') {
                    const userTx = db.transaction(['userData'], 'readwrite');
                    const userStore = userTx.objectStore('userData');
                    userStore.put({
                        id: 'userSettings',
                        ...payload.userData,
                        syncedAt: payload.syncedAt || new Date().toISOString()
                    });
                    debugLog(`👤 User settings updated in IndexedDB`);
                    debugLog(`   Language: ${payload.userData.language}, Business: ${payload.userData.businessName || 'N/A'}`);
                }
                
                // Update last activity
                const actTx = db.transaction(['activity'], 'readwrite');
                const actStore = actTx.objectStore('activity');
                actStore.put({
                    id: 'lastSync',
                    timestamp: Date.now(),
                    syncInfo: payload.dataCount || {}
                });
                
                debugLog(`✅ Comprehensive sync complete! Synced at ${payload.syncedAt}`);
                break;
        }
    } catch (error) {
        console.warn('⚠️ Engagement message handling failed:', error);
    }
}

debugLog('✅ Fast Service Worker ready!');