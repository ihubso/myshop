let currentRefundSale = null;
document.getElementById('openRefundHistoryBtn')?.addEventListener('click', renderRefundHistoryModal);


async function handleRefundClick(saleId) {
    const btn = document.getElementById(`refund-btn-${saleId}`);
    if (btn) {
        // Show loading
        btn.disabled = true;
        btn.classList.add('opacity-70', 'cursor-wait');
        btn.querySelector('.refund-btn-text').classList.add('opacity-0');
        btn.querySelector('.refund-btn-loader').classList.remove('hidden');
    }
    
    try {
        await openRefundModal(saleId);
    } finally {
        // Reset button (will be done by openRefundModal or modal events)
    }
}
window.openRefundModal = async function(saleId) {
    await populateExchangeProductList(); 
    if (!currentUser || (currentUser.role !== 'administrator')) {
        showMessageModal(translate('only_admins_can_process_refunds') || 'Only administrators can process refunds or returns.');
        return;
    }

    const sale = sales.find(s => s.id === saleId);
    if (!sale) return;
 
    const paymentType = sale.paymentType || sale.payment_type || 'Cash';
    const isCreditPayment = paymentType === 'Cash (Credit)' || 
                           paymentType === 'Credit Payment' || 
                           paymentType === 'credit-payment' ||
                           sale.type === 'credit-payment' ||
                           sale.type === 'Credit Payment';
    
    if (isCreditPayment) {
        showMessageModal(translate('credit_payment_cannot_be_refunded') || 
                        'Credit payment transactions cannot be refunded');
        return;
    }

    currentRefundSale = sale;
    document.getElementById('refundSaleInfo').textContent =
        `${translate('product_colon') || 'Product:'} ${sale.productName}, ${translate('quantity_colon') || 'Qty:'} ${sale.quantity}, ${translate('amount_colon') || 'Amount:'} ${formatCurrency(sale.price)}`;
    document.getElementById('refundQuantityInput').value = sale.quantity;
    document.getElementById('refundPriceInput').value = Math.round(sale.price);
    document.getElementById('refundReasonInput').value = '';

    openModal('refundModal');
    setTimeout(() => {
        const btn = document.getElementById(`refund-btn-${saleId}`);
        if (btn) {
            btn.disabled = false;
            btn.classList.remove('opacity-70', 'cursor-wait');
            btn.querySelector('.refund-btn-text').classList.remove('opacity-0');
            btn.querySelector('.refund-btn-loader').classList.add('hidden');
        }
    }, 300);
};


window.submitRefund = async function() {
    // Get input values
    const qty = parseFloat(document.getElementById('refundQuantityInput').value);
    const refundPrice = parseFloat(document.getElementById('refundPriceInput').value);
    const username = currentUser ? currentUser.username : 'Unknown';
    const reason = document.getElementById('refundReasonInput').value.trim();
    let productName = currentRefundSale?.productName || currentRefundSale?.product_name || '';
    const isExchange = document.getElementById('isExchangeCheckbox')?.checked;
    const exchangeProductName = document.getElementById('exchangeSearchInput')?.value.trim();
    const extraPayment = parseFloat(document.getElementById('exchangeExtraPaymentInput')?.value || 0);

    if (!currentRefundSale) {
        showMessageModal(translations[currentLanguage]?.no_sale_selected_refund || 'No sale selected for refund.');
        return;
    }

    // ========== VALIDATIONS ==========
    if (isNaN(qty) || qty <= 0) {
        showMessageModal(translations[currentLanguage]?.refund_quantity_invalid || 'Refund quantity must be greater than 0.');
        return;
    }
    if (qty > currentRefundSale.quantity) {
        showMessageModal(translations[currentLanguage]?.refund_quantity_exceeds || 'Refund quantity exceeds the sold quantity.');
        return;
    }
    if (isNaN(refundPrice) || refundPrice < 0) {
        showMessageModal(translations[currentLanguage]?.refund_price_invalid || 'Refund price must be a valid non-negative number.');
        return;
    }
    if (!reason || reason.length < 5) {
        showMessageModal(translations[currentLanguage]?.refund_reason_required || 'Please provide a valid reason for refund (at least 5 characters).');
        return;
    }
    if (currentRefundSale.refundOf || currentRefundSale.refund_of) {
        showMessageModal(translations[currentLanguage]?.sale_already_refunded || 'This sale is already a refund and cannot be refunded again.');
        return;
    }

    // Exchange validation
    let exchangeItem = null;
    if (isExchange) {
        if (!exchangeProductName) {
            showMessageModal(translations[currentLanguage]?.select_exchange_product || 'Please select the product to exchange with.');
            return;
        }
        exchangeItem = getSelectedExchangeItem('exchangeSearchInput');
        if (!exchangeItem) {
            showMessageModal(
                (translations[currentLanguage]?.exchange_item_not_found || 'Exchange item not found') + `: "${exchangeProductName}"`
            );
            return;
        }
        const availableQty = Number(exchangeItem.quantity) || 0;
        if (availableQty < qty) {
            showMessageModal(
                (translations[currentLanguage]?.exchange_insufficient_stock || 'Not enough stock') +
                `: "${exchangeItem.name}" has only ${availableQty}, you need ${qty}.`
            );
            return;
        }
    }

    if (typeof showLoading === 'function') showLoading();
    if (typeof closeRefundModal === 'function') closeRefundModal();

    try {
        const client = getSB();
        if (!client) throw new Error('Database not connected');

        const currentBusinessId = currentUser?.business_id || businessInfo?.id || await getBusinessId() || null;
        const currentUserId = await getcurrentUserId();
        const now = new Date().toISOString();


        console.log('📝 Processing refund server-side...');
        const refundData = {
            original_sale_id: currentRefundSale.id,
            product_name: productName,
            quantity: qty,
            price: refundPrice,
            refund_reason: isExchange
                ? `Item exchanged: ${productName} → ${exchangeProductName}${extraPayment > 0 ? ` (+${extraPayment} ${currentCurrency || 'FCFA'} extra)` : ''}`
                : reason,
            payment_type: isExchange ? 'Exchange' : 'Refund',
            exchange_product_name: isExchange ? exchangeProductName : null,
            exchange_product_id: isExchange ? exchangeItem?.id : null,
            exchange_quantity: isExchange ? qty : 0,
            extra_paid: isExchange ? extraPayment : 0,
            username: username,
            date_refunded: new Date().toISOString().slice(0, 10)
        };

        const { data: refundResult, error: refundError } =  await callSecureRPC('insert_refund_secure', {
            p_user_id: currentUserId,
            p_record: refundData,
            
        });

        if (refundError) throw new Error('Failed to save refund: ' + refundError.message);
        console.log('✅ Refund record saved + original sale updated:', refundResult);

        // ========== 2. UPDATE STOCK FOR RETURNED ITEM ==========
        // Find the stock item based on the original sale's product_id or name
        let stockItem = null;
        if (currentRefundSale.product_id) {
            stockItem = stock.find(item => item.id === currentRefundSale.product_id);
        }
        if (!stockItem) {
            stockItem = stock.find(item => 
                item.name && item.name.toLowerCase().trim() === productName.toLowerCase().trim()
            );
        }

        let returnedItemUpdated = false;
        if (stockItem) {
            const oldQuantity = parseFloat(stockItem.quantity) || 0;
            const newQuantity = oldQuantity + qty;
            stockItem.quantity = newQuantity;
            returnedItemUpdated = true;

            const { error: stockError } =  await callSecureRPC('update_stock_secure', {
                p_id: stockItem.id,
                p_record: { quantity: newQuantity },
                
            });

            if (stockError) throw new Error('Failed to update returned stock: ' + stockError.message);

             await callSecureRPC('insert_stock_history_secure', {
                p_user_id: currentUserId,
                p_record: {
                    item_name: stockItem.name,
                    action: isExchange ? 'Item Exchanged (Returned to Stock)' : 'Item Refunded',
                    quantity_change: `+${qty}`,
                    username: username,
                   
                    timestamp: now
                },
                
            });

            console.log(`✅ Returned stock updated: ${stockItem.name} ${oldQuantity} → ${newQuantity}`);
        }

        // ========== 3. UPDATE STOCK FOR EXCHANGED ITEM ==========
        let exchangedItemUpdated = false;
        if (isExchange && exchangeItem) {
            const oldExchangeQty = parseFloat(exchangeItem.quantity) || 0;
            const newExchangeQty = oldExchangeQty - qty;
            exchangeItem.quantity = newExchangeQty;
            exchangedItemUpdated = true;

            const { error: exchError } =  await callSecureRPC('update_stock_secure', {
                p_id: exchangeItem.id,
                p_record: { quantity: newExchangeQty },
                
            });

            if (exchError) throw new Error('Failed to update exchanged stock: ' + exchError.message);

             await callSecureRPC('insert_stock_history_secure', {
                p_user_id: currentUserId,
                p_record: {
                    id: crypto.randomUUID(),
                    item_name: exchangeItem.name,
                    action: 'Item Exchanged (Given to Customer)',
                    quantity_change: `-${qty}`,
                    username: username,
                   
                    timestamp: now
                },
                
            });

            console.log(`✅ Exchange stock updated: ${exchangeItem.name} ${oldExchangeQty} → ${newExchangeQty}`);
        }

        // ========== 4. REFRESH DATA ==========
        try {
            const yearToLoad = typeof year !== 'undefined' ? year : new Date().getFullYear();
            await Promise.all([
                typeof loadSalesForYear === 'function' ? loadSalesForYear(yearToLoad) : Promise.resolve(),
                typeof loadStock === 'function' ? loadStock() : Promise.resolve(),
                typeof loadStockHistory === 'function' ? loadStockHistory() : Promise.resolve()
            ]);
        } catch (refreshErr) {
            console.warn('Refresh error:', refreshErr);
        }

        // ========== 5. SUCCESS MESSAGE ==========
        let successMessage = `✅ ${isExchange ? 'EXCHANGE' : 'REFUND'} PROCESSED!\n\n`;
        successMessage += `📋 Item: ${productName}\n`;
        successMessage += `📋 Quantity: ${qty}\n`;
        successMessage += `📋 Amount: ${typeof formatCurrency === 'function' ? formatCurrency(refundPrice) : refundPrice}\n`;

        if (isExchange) {
            successMessage += `🔄 Exchanged to: ${exchangeProductName}\n`;
            if (extraPayment > 0) successMessage += `💰 Extra: ${extraPayment}\n`;
        }

        successMessage += `\n📦 Stock:\n`;
        successMessage += returnedItemUpdated ? `✅ ${productName}: +${qty}\n` : `⚠️ Stock not updated\n`;
        if (isExchange) {
            successMessage += exchangedItemUpdated ? `✅ ${exchangeProductName}: -${qty}\n` : `⚠️ Exchange stock not updated\n`;
        }

        if (typeof hideLoading === 'function') hideLoading();
        showMessageModal(successMessage, 'success', 7000);
        currentRefundSale = null;

    } catch (err) {
        console.error('❌ Failed to process refund:', err);
        if (typeof hideLoading === 'function') hideLoading();
        showMessageModal(`Failed to process refund: ${err.message}`);
        return;
    }
};
function closeRefundModal() {
    const modal = document.getElementById('refundModal');
    if (modal) {
                modal.classList.remove('show');
    document.body.style.overflow = '';
    }


    setTimeout(() => {
        modal.classList.add('hidden');
    }, 300);
}


function isRefundValid(saleDateString) {
    const duration = businessInfo.warrantyDuration;
    const unit = businessInfo.warrantyUnit;

    // 1. If no guarantee is set, refund is always allowed (unless other logic applies)
    if (unit === 'none' || duration === 0) {
        return true; 
    }

    const saleDate = new Date(saleDateString);
    const now = new Date();
    
    let expires = new Date(saleDate);

    // 2. Calculate Expiration Date
    if (unit === 'days') {
        expires.setDate(expires.getDate() + duration);
    } else if (unit === 'weeks') {
        expires.setDate(expires.getDate() + (duration * 7));
    } else if (unit === 'months') {
        expires.setMonth(expires.getMonth() + duration);
    } else if (unit === 'years') {
        expires.setFullYear(expires.getFullYear() + duration);
    }

    // 3. Check if the current date is before the expiration date
    return now <= expires;
}

async function renderRefundHistoryModal() {
    history.pushState({ view: 'sales', subsection: 'refundHistory' }, '', window.location.href);
    window.currentSalesSubsection = 'refundHistory';
    const tbody = document.getElementById('refundHistoryTableBody');
    const noMsg = document.getElementById('noRefundMessage');

    // Get date filters
    const startDateInput = document.getElementById('refundHistoryStartDate');
    const endDateInput = document.getElementById('refundHistoryEndDate');

    let startDateStr = startDateInput.value;
    let endDateStr = endDateInput.value;

    // Default to today if no dates
    if (!startDateStr && !endDateStr) {
        const today = new Date();
        const yyyy = today.getFullYear();
        const mm = String(today.getMonth() + 1).padStart(2, '0');
        const dd = String(today.getDate()).padStart(2, '0');
        const todayStr = `${yyyy}-${mm}-${dd}`;
        startDateStr = todayStr;
        endDateStr = todayStr;
        startDateInput.value = todayStr;
        endDateInput.value = todayStr;
    }

    showLoading();

    try {
        const client = getSB();
        const businessId = await getBusinessId();

        // 🚨 Fetch from the new refunds table
        const { data: refunds, error } =  await callSecureRPC('get_refunds_list_secure', {
            p_start_date: startDateStr,
            p_end_date: endDateStr
        });

        if (error) throw error;

        const refundList = Array.isArray(refunds) ? refunds : [];

        // Clear table
        tbody.innerHTML = '';

        if (refundList.length === 0) {
            noMsg.classList.remove('hidden');
            noMsg.textContent = translations[currentLanguage]?.no_refunds_found || 'No refunds found for selected period';
        } else {
            noMsg.classList.add('hidden');
        }

        refundList.forEach(refund => {
            const isExchange = refund.payment_type === 'Exchange';
            const tr = document.createElement('tr');
            tr.className = 'hover:bg-gray-50';

            const reasonText = refund.refund_reason || 'No reason given';

            tr.innerHTML = `
                <td class="px-4 py-2 border">${refund.product_name || '-'}</td>
                <td class="px-4 py-2 text-center border">${refund.quantity || 0}</td>
                <td class="px-4 py-2 text-right border">${formatCurrency(refund.price || 0)}</td>
                <td class="px-4 py-2 border">${reasonText}</td>
                <td class="px-4 py-2 border">${refund.date_refunded || 'N/A'}</td>
                <td class="px-4 py-2 text-xs font-mono border">${refund.original_sale_id || '—'}</td>
                <td class="px-4 py-2 border">${refund.original_sale_date || '—'}</td>
            `;
            tbody.appendChild(tr);
        });

        openRefundHistoryModal();
        translateUI();

    } catch (error) {
        console.error('Failed to load refunds:', error);
        showMessageModal(translations[currentLanguage]?.error_loading_refunds || "Error loading refund history.");
    } finally {
        hideLoading();
    }
}

document.getElementById('applyRefundFilterBtn')?.addEventListener('click', renderRefundHistoryModal);

async function populateExchangeProductList() {
    const list = document.getElementById('exchangeProductList');
    if (!list) return;

    list.innerHTML = '';

    try {
        const client = typeof getSB === 'function' ? getSB() : window._sb;
        if (!client) {
            console.warn('populateExchangeProductList: no Supabase client');
            return;
        }

        const currentBusinessId =
            currentUser?.business_id ||
            businessInfo?.id ||
            await getBusinessId() ||
            null;

        if (!currentBusinessId) {
            console.warn('populateExchangeProductList: no business id');
            return;
        }

        const { data, error } =  await callSecureRPC('get_exchange_products_secure', {
            
        });

        if (error) {
            console.error('get_exchange_products_secure failed:', error);
            return;
        }

        const items = Array.isArray(data) ? data : [];

        // Stash the items on the div so getSelectedExchangeItem can read them
        list._items = items;

        // Build clickable suggestion rows
        items.forEach(item => {
            const row = document.createElement('div');
            row.classList.add('autocomplete-suggestion-item');
            row.dataset.id       = item.id;
            row.dataset.quantity = item.quantity;
            row.dataset.price    = item.price;
            row.dataset.name     = item.name;
            row.textContent      = `${item.name} — ${item.quantity} in stock`;
            row.style.cursor     = 'pointer';

            row.addEventListener('click', () => {
                const input = document.getElementById('exchangeSearchInput');
                if (input) input.value = item.name;
                list.classList.add('hidden');
            });

            list.appendChild(row);
        });

        console.log(`✅ Exchange suggestions populated with ${items.length} product(s)`);
    } catch (err) {
        console.error('populateExchangeProductList error:', err);
    }
}
const exchangeSearchInput = document.getElementById('exchangeSearchInput');
const exchangeProductList = document.getElementById('exchangeProductList');

exchangeSearchInput?.addEventListener('input', () => {
    const query = exchangeSearchInput.value.trim().toLowerCase();
    const items = exchangeProductList?._items || [];

    if (!query) {
        exchangeProductList.classList.add('hidden');
        return;
    }

    // Filter the already-fetched items in memory
    const matching = items.filter(it =>
        it.name && it.name.toLowerCase().includes(query)
    );

    exchangeProductList.innerHTML = '';

    if (matching.length === 0) {
        exchangeProductList.classList.add('hidden');
        return;
    }

    matching.forEach(item => {
        const row = document.createElement('div');
        row.classList.add('autocomplete-suggestion-item');
        row.dataset.id       = item.id;
        row.dataset.quantity = item.quantity;
        row.dataset.price    = item.price;
        row.dataset.name     = item.name;
        row.textContent      = `${item.name} — ${item.quantity} in stock`;
        row.style.cursor     = 'pointer';

        row.addEventListener('click', () => {
            exchangeSearchInput.value = item.name;
            exchangeProductList.classList.add('hidden');
        });

        exchangeProductList.appendChild(row);
    });

    exchangeProductList.classList.remove('hidden');
});

// Close the suggestion div when clicking outside
document.addEventListener('click', (event) => {
    if (!exchangeSearchInput?.contains(event.target) &&
        !exchangeProductList?.contains(event.target)) {
        exchangeProductList?.classList.add('hidden');
    }
});
function getSelectedExchangeItem(inputId = 'exchangeSearchInput') {
    const input = document.getElementById(inputId);
    if (!input) return null;

    const pickedName = input.value.trim().toLowerCase();
    if (!pickedName) return null;

    const list = document.getElementById('exchangeProductList');
    if (!list || !Array.isArray(list._items)) return null;

    // Find item whose name matches what the user picked (case + trim insensitive)
    const match = list._items.find(
        it => it.name && it.name.trim().toLowerCase() === pickedName
    );

    if (!match) return null;

    return {
        id:       match.id,
        name:     match.name,
        quantity: Number(match.quantity) || 0,
        price:    Number(match.price) || 0,
        type:     'product'
    };
}
document.getElementById('isExchangeCheckbox')?.addEventListener('change', function () {
    document.getElementById('exchangeSection').classList.toggle('hidden', !this.checked);

});

function openRefundHistoryModal() {
    const modal = document.getElementById('refundHistoryModal');
    modal.classList.remove('hidden');
    
    modal.classList.add('show');
    document.body.style.overflow = 'hidden';
        openModal('refundHistoryModal');

}
function closeRefundHistoryModal() {
    const modal = document.getElementById('refundHistoryModal');
    modal.classList.remove('show');
    document.body.style.overflow = '';

    setTimeout(() => {
        modal.classList.add('hidden');
    }, 300);
}

async function openCustomReceiptsList() {
    const modal = document.getElementById('customReceiptsListModal');
    const container = document.getElementById('customReceiptsListContainer');
    if (!modal || !container) return;

    const shouldOpenModal = modal.classList.contains('hidden');
    modal.classList.remove('hidden');
    if (shouldOpenModal) openModal('customReceiptsListModal');
    container.setAttribute('aria-busy', 'true');
    container.innerHTML = Array.from({ length: 5 }, () => `
        <div class="custom-receipt-skeleton" aria-hidden="true">
            <div class="custom-receipt-skeleton-copy">
                <span></span>
                <span></span>
            </div>
            <div class="custom-receipt-skeleton-actions">
                <span></span>
                <span></span>
            </div>
        </div>
    `).join('');

    const refreshButton = document.getElementById('customReceiptsRefreshBtn');
    if (refreshButton) refreshButton.disabled = true;

    try {
        let timeoutId;
        const request = (async () => {
            const client = getSB();
            if (!client) throw new Error('Database connection is unavailable');
            const businessId = await getBusinessId();
            const { data, error } =  await callSecureRPC('get_customer_receipts_list_secure', {
               
            });
            if (error) throw error;
            return data;
        })();
        const timeout = new Promise((resolve, reject) => {
            timeoutId = setTimeout(() => {
                const error = new Error('Loading receipts timed out');
                error.name = 'TimeoutError';
                reject(error);
            }, 15000);
        });
        const receipts = await Promise.race([request, timeout]).finally(() => clearTimeout(timeoutId));

        if (!receipts || receipts.length === 0) {
            container.innerHTML = '<p class="custom-receipts-empty">No saved receipts yet.</p>';
            return;
        }

        container.textContent = '';
        receipts.forEach(receipt => {
            const dateStr = new Date(receipt.date).toLocaleDateString();
            const card = document.createElement('div');
            card.className = 'custom-receipt-item';

            const details = document.createElement('div');
            details.className = 'custom-receipt-details';
            const receiptId = document.createElement('div');
            receiptId.className = 'custom-receipt-id';
            receiptId.textContent = receipt.receipt_id || '';
            const summary = document.createElement('div');
            summary.className = 'custom-receipt-summary';
            summary.textContent = `${dateStr} • ${receipt.customer_name || 'No Customer'}`;
            details.append(receiptId, summary);

            const actions = document.createElement('div');
            actions.className = 'custom-receipt-actions';
            const amount = document.createElement('div');
            amount.className = 'custom-receipt-amount';
            amount.textContent = formatCurrency(receipt.amount_paid || 0);

            const viewButton = document.createElement('button');
            viewButton.type = 'button';
            viewButton.className = 'custom-receipt-action custom-receipt-view';
            viewButton.textContent = 'View';
            viewButton.addEventListener('click', () => openCustomReceiptForViewing(receipt.receipt_id));

            const editButton = document.createElement('button');
            editButton.type = 'button';
            editButton.className = 'custom-receipt-action custom-receipt-edit';
            editButton.textContent = 'Edit';
            editButton.addEventListener('click', () => openCustomReceiptForEditing(receipt.receipt_id));

            actions.append(amount, viewButton, editButton);
            card.append(details, actions);
            container.appendChild(card);
        });

        // Add search functionality
        const searchInput = document.getElementById('searchCustomReceiptInput');
        searchInput.oninput = (e) => {
            const term = e.target.value.toLowerCase();
            const items = container.querySelectorAll('.custom-receipt-item');
            items.forEach(item => {
                if (item.textContent.toLowerCase().includes(term)) {
                    item.style.display = 'flex';
                } else {
                    item.style.display = 'none';
                }
            });
        };

    } catch (err) {
        console.error('Error loading custom receipts:', err);
        const message = document.createElement('p');
        message.className = 'custom-receipts-error';
        message.textContent = err.name === 'TimeoutError'
            ? 'Loading timed out. Check your connection and try again.'
            : 'Could not load receipts. Check your connection and try again.';
        const retryButton = document.createElement('button');
        retryButton.type = 'button';
        retryButton.className = 'custom-receipts-retry';
        retryButton.textContent = 'Try again';
        retryButton.addEventListener('click', openCustomReceiptsList);
        container.replaceChildren(message, retryButton);
    } finally {
        container.setAttribute('aria-busy', 'false');
        if (refreshButton) refreshButton.disabled = false;
    }
}

async function openCustomReceiptForViewing(receiptId) {
    await openCustomReceipt(receiptId, false);
}

// 2. Open a specific receipt for editing
async function openCustomReceiptForEditing(receiptId) {
    await openCustomReceipt(receiptId, true);
}

async function openCustomReceipt(receiptId, edit) {
    try {
        const client = getSB();
        const businessId = await getBusinessId();
        const { data: receipt, error } =  await callSecureRPC('get_customer_receipt_secure', {
            p_receipt_id: receiptId,
           
        });

        if (error || !receipt) throw new Error('Receipt not found');

        let items = receipt.items;
        if (typeof items === 'string') items = JSON.parse(items);
        if (!Array.isArray(items)) {
            throw new Error('Receipt items are invalid');
        }

        const saleData = {
            id: receipt.receipt_id,
            receipt_id: receipt.receipt_id,
            receiptId: receipt.receipt_id,
            date: receipt.date,
            dateSold: receipt.date,
            items,
            customerName: receipt.customer_name,
            customer: receipt.customer_name,
            customer_phone: receipt.customer_phone,
            amountPaid: receipt.amount_paid,
            balanceDue: receipt.balance_due,
            advancePaymentAmount: receipt.advance_payment_amount,
            paymentType: receipt.payment_type_display,
            paymentTypeDisplay: receipt.payment_type_display,
            public_token: receipt.public_token || '',
            cashier: receipt.cashier || currentUser?.username || 'Cashier'
        };

        document.getElementById('customReceiptsListModal')?.classList.add('hidden');
        await showReceiptFromData(saleData);

        if (edit) await enableEditingExistingReceipt(saleData);

    } catch (err) {
        console.error('Error opening custom receipt:', err);
        showMessageModal('Failed to open receipt: ' + err.message);
    }
}

// 3. Setup the editing state for an existing receipt
async function enableEditingExistingReceipt(saleData) {
            
        // Show modal
        const receiptModal = document.getElementById('receiptModal');
        if (receiptModal) {
                receiptModal.classList.remove('hidden'); 
                         openModal('receiptModal');   document.body.appendChild(receiptModal); 
                                              console.log("Before:", history.length);
                           window.history.pushState({modal: true,modalId:'receiptModal' }, '', window.location.href);
                               console.log("After:", history.length);
              console.log(history.state); 
             
            // Make modal cover 100% of the screen
            receiptModal.style.position = 'fixed';
            receiptModal.style.top = '0';
            receiptModal.style.left = '0';
            receiptModal.style.width = '100vw';
            receiptModal.style.height = '100vh';
            receiptModal.style.zIndex = '9999';
            receiptModal.style.background = 'rgba(0,0,0,0.6)';
            
            // Make modal-content fill the modal
            const modalContent = receiptModal.querySelector('.receipt-content');
            if (modalContent) {
                modalContent.style.width = '100vw';
                modalContent.style.height = '100vh';
                modalContent.style.maxWidth = '100vw';
                modalContent.style.maxHeight = '100vh';
                modalContent.style.borderRadius = '0';
                modalContent.style.boxShadow = 'none';
                modalContent.style.padding = '0';
                modalContent.style.overflow = 'auto';
                modalContent.style.background = '#fff';
            }
        }
    // Hide the "Done" button, show the "Save Changes" button
    const doneBtn = document.getElementById('doneEditingBtn');
    const saveBtn = document.getElementById('saveReceiptModificationsBtn');

    if (doneBtn) doneBtn.classList.add('hidden');
    if (saveBtn) {
        saveBtn.classList.remove('hidden');
        // Remove old listener and add fresh one
        const newSaveBtn = saveBtn.cloneNode(true);
        saveBtn.parentNode.replaceChild(newSaveBtn, saveBtn);
        newSaveBtn.addEventListener('click', saveReceiptToServer);
    }

   
    const tbody = document.getElementById('receiptItemsTableBody');
    if (tbody) {
        tbody.innerHTML = '';

        // Ensure items is an array
        let items = saleData.items;
        if (typeof items === 'string') {
            try { items = JSON.parse(items); } catch(e) { items = []; }
        }
        if (!Array.isArray(items)) items = [];

        // Add each item to the table
        items.forEach(item => {
            const row = document.createElement('tr');
            row.className = 'receipt-item-row';
            const nameCell = document.createElement('td');
            nameCell.className = 'px-4 py-2 text-sm';
            const nameInput = document.createElement('input');
            nameInput.type = 'text';
            nameInput.className = 'item-name-input border px-2 py-1 rounded w-full';
            nameInput.value = item.name || item.productName || '';
            nameInput.dataset.field = 'name';
            nameCell.appendChild(nameInput);

            const typeCell = document.createElement('td');
            typeCell.className = 'px-4 py-2 text-sm';
            const typeInput = document.createElement('select');
            typeInput.className = 'item-type-input border px-2 py-1 rounded w-full';
            typeInput.dataset.field = 'type';
            ['product', 'service'].forEach(type => {
                const option = document.createElement('option');
                option.value = type;
                option.textContent = type === 'product' ? 'Product' : 'Service';
                typeInput.appendChild(option);
            });
            typeInput.value = item.type === 'service' ? 'service' : 'product';
            typeCell.appendChild(typeInput);

            const quantity = Number(item.quantity) || 1;
            const storedPrice = Number(item.price ?? item.total ?? item.amount) || 0;
            const quantityCell = document.createElement('td');
            quantityCell.className = 'px-4 py-2 text-sm text-right';
            const quantityInput = document.createElement('input');
            quantityInput.type = 'number';
            quantityInput.className = 'item-quantity-input border px-2 py-1 rounded w-20 text-right';
            quantityInput.value = quantity;
            quantityInput.min = '0';
            quantityInput.step = '0.01';
            quantityInput.dataset.field = 'quantity';
            quantityCell.appendChild(quantityInput);

            const priceCell = document.createElement('td');
            priceCell.className = 'px-4 py-2 text-sm text-right';
            const priceInput = document.createElement('input');
            priceInput.type = 'number';
            priceInput.className = 'item-price-input border px-2 py-1 rounded w-24 text-right';
            priceInput.value = storedPrice / quantity;
            priceInput.min = '0';
            priceInput.step = '0.01';
            priceInput.dataset.field = 'price';
            priceCell.appendChild(priceInput);

            const subtotalCell = document.createElement('td');
            subtotalCell.className = 'px-4 py-2 text-sm font-semibold text-right';
            const subtotalDisplay = document.createElement('span');
            subtotalDisplay.className = 'item-subtotal-display';
            subtotalCell.appendChild(subtotalDisplay);

            row.append(nameCell, typeCell, quantityCell, priceCell, subtotalCell);
            tbody.appendChild(row);
            setupRowInputEvents(row);
        });

        // Fill remaining rows with empty inputs
        for (let i = items.length; i < 13; i++) {
            const row = document.createElement('tr');
            row.className = 'receipt-item-row';
            row.innerHTML = `
                <td class="px-4 py-2 text-sm"><input type="text" class="item-name-input border px-2 py-1 rounded w-full" data-field="name"></td>
                <td class="px-4 py-2 text-sm"><select class="item-type-input border px-2 py-1 rounded w-full" data-field="type"><option value="product">Product</option><option value="service">Service</option></select></td>
                <td class="px-4 py-2 text-sm text-right"><input type="number" class="item-quantity-input border px-2 py-1 rounded w-20 text-right" value="1" min="0" data-field="quantity"></td>
                <td class="px-4 py-2 text-sm text-right"><input type="number" class="item-price-input border px-2 py-1 rounded w-24 text-right" value="0" min="0" data-field="price"></td>
                <td class="px-4 py-2 text-sm font-semibold text-right"><span class="item-subtotal-display">0.00</span></td>
            `;
            tbody.appendChild(row);
            setupRowInputEvents(row);
        }

        // Update totals
        updateReceiptTotals();
    }
}

const receiptMakerButton = document.getElementById('receiptMakerBtn');
const receiptMakerModal = document.getElementById('receiptMakerModal');
if (receiptMakerButton && receiptMakerModal) {
    receiptMakerButton.addEventListener('click', () => {
        receiptMakerModal.classList.remove('hidden');
        openModal('receiptMakerModal');
    });

    receiptMakerModal.addEventListener('click', event => {
        if (event.target.closest('#createNewReceiptBtn, #customReceiptsBtn')) {
            receiptMakerModal.classList.add('hidden');
        }
    }, true);
}

document.getElementById('customReceiptsRefreshBtn')?.addEventListener('click', openCustomReceiptsList);

