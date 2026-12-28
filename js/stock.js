
// ═══════════════════════════════════════════════════════════════════
async function toggleStorefrontFromModal(item) {
    const btn = document.getElementById('modalStorefrontBtn');
    const btnText = document.getElementById('modalStorefrontBtnText');
    const originalText = btnText.textContent;
    
    btn.disabled = true;
    btnText.textContent = 'Processing...';

    try {
        const enabled = !(item.show_in_storefront === true);
        
        // Validate: can't show out-of-stock
        if (enabled && (item.quantity || 0) <= 0) {
            throw new Error('Cannot show out-of-stock product. Add stock first.');
        }

        const sessionToken = localStorage.getItem('sessionToken');
        const fingerprint = await getDeviceFingerprint();

        const res = await fetch(`${window.ENV.MYSHOPSUPABASE_URL}/functions/v1/db-rpc`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${window.ENV.MYSHOPSUPABASE_ANON_KEY}`
            },
            body: JSON.stringify({
                action: 'toggle_storefront_product_secure',
                params: {
                    p_stock_id: item.id,
                    p_enabled: enabled,
                   
                },
                sessionToken,
                deviceFingerprint: fingerprint
            })
        });

        const data = await res.json();
        if (!res.ok || !data.success) {
            throw new Error(data.error || 'Failed to toggle');
        }

        // Update local item
        item.show_in_storefront = enabled;

        // Update button
        btnText.textContent = enabled ? 'Remove from Storefront' : 'Show in Storefront';
        btn.className = enabled
            ? 'bg-gradient-to-r from-red-500 to-red-600 hover:from-red-600 hover:to-red-700 text-white font-semibold py-3 px-6 rounded-lg shadow-lg transition duration-300 ease-in-out transform hover:scale-105 flex items-center'
            : 'bg-gradient-to-r from-emerald-500 to-emerald-600 hover:from-emerald-600 hover:to-emerald-700 text-white font-semibold py-3 px-6 rounded-lg shadow-lg transition duration-300 ease-in-out transform hover:scale-105 flex items-center';

        showMessageModal(
            enabled ? '✅ Product added to storefront!' : '✅ Product removed from storefront',
            'success',
            2000
        );

        // Refresh stock table in background
        if (typeof renderStock === 'function') renderStock();

    } catch (err) {
        console.error('Toggle storefront error:', err);
        showMessageModal('❌ ' + err.message, 'error');
        btnText.textContent = originalText;
    } finally {
        btn.disabled = false;
    }
}

// ═══════════════════════════════════════════════════════════════════
// TOGGLE FEATURED FROM MODAL
// ═══════════════════════════════════════════════════════════════════
async function toggleFeaturedFromModal(item) {
    const btn = document.getElementById('modalFeaturedBtn');
    const btnText = document.getElementById('modalFeaturedBtnText');
    const originalText = btnText.textContent;

    btn.disabled = true;
    btnText.textContent = 'Processing...';

    try {
        const featured = !(item.is_featured === true);

        // Validate: can only feature storefront items
        if (featured && !item.show_in_storefront) {
            throw new Error('Enable "Show in Storefront" first before featuring.');
        }

        const sessionToken = localStorage.getItem('sessionToken');
        const fingerprint = await getDeviceFingerprint();

        const res = await fetch(`${window.ENV.MYSHOPSUPABASE_URL}/functions/v1/db-rpc`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${window.ENV.MYSHOPSUPABASE_ANON_KEY}`
            },
            body: JSON.stringify({
                action: 'toggle_stock_featured_secure',
                params: {
                    p_stock_id: item.id,
                    p_featured: featured,
                    
                },
                sessionToken,
                deviceFingerprint: fingerprint
            })
        });

        const data = await res.json();
        if (!res.ok || !data.success) {
            throw new Error(data.error || 'Failed to toggle featured');
        }

        item.is_featured = featured;

        btnText.textContent = featured ? 'Unfeature' : 'Feature Product';
        btn.className = featured
            ? 'bg-gradient-to-r from-slate-500 to-slate-600 hover:from-slate-600 hover:to-slate-700 text-white font-semibold py-3 px-6 rounded-lg shadow-lg transition duration-300 ease-in-out transform hover:scale-105 flex items-center'
            : 'bg-gradient-to-r from-yellow-500 to-yellow-600 hover:from-yellow-600 hover:to-yellow-700 text-white font-semibold py-3 px-6 rounded-lg shadow-lg transition duration-300 ease-in-out transform hover:scale-105 flex items-center';

        showMessageModal(
            featured 
                ? '⭐ Product featured — will show first in storefront!' 
                : '☆ Product unfeatured',
            'success',
            2000
        );

        if (typeof renderStock === 'function') renderStock();

    } catch (err) {
        console.error('Toggle featured error:', err);
        showMessageModal('❌ ' + err.message, 'error');
        btnText.textContent = originalText;
    } finally {
        btn.disabled = false;
    }
}

    
    document.getElementById('stockSubcategoryFilter')?.addEventListener('change', renderStock);
       stockCategoryFilter.addEventListener('change', renderStock);
           searchItems.addEventListener('input', filterStock);

       document.querySelectorAll('.back-to-options-btn').forEach(button => {
        button.addEventListener('click', showStockManagement); // Goes back to the stock options modal
    });
      async function showCurrentStockSection() {
        history.pushState({ view: 'stock', subsection: 'currentStock' }, '', window.location.href);
    window.currentStockSubsection = 'currentStock';
        stockOptionsModal.classList.add('hidden');
       
        currentStockSection.classList.remove('hidden');
           openModal('currentStockSection');
          await loadStockTOSAVE();
             renderStock();
        await loadSalesForYear(year);
     
        
    }

async function showStockManagement() { 
    try {
        // Check if user has permission
        if (!currentUser) {
            showMessageModal(translate('please_login_first'));
             setTimeout(() => {
            window.location.href = '/login/';
        }, 1000);
            return;
        }
        
        if (currentUser.role === 'administrator' || currentUser.role === 'manager') {
            
            document.title = "StocksalesApp -> Let's take a look at the shop inventory items";
            goToTop();
            // Hide UI elements
            hideHomeOverlay();
            cleanupMemory();
            closeBusinessModal();
            closeReminder();
            
            // Handle dashboard containers
            const dashboardContainer = document.getElementById('main-dashboard-container');
            if (dashboardContainer) {
                dashboardContainer.classList.add('nosee');
                dashboardContainer.classList.remove('see');
            }
            
            stopUnifiedDashboard();
            
            const dashcontainer = document.getElementById('dashcontainer');
            if (dashcontainer) {
                dashcontainer.classList.add('hidden');
            }
            
            // Hide other sections
            if (salesManagementSection) salesManagementSection.classList.add('hidden');
            if (stockManagementSection) stockManagementSection.classList.remove('hidden');
            
            if (typeof hideAllStockSubSections === 'function') hideAllStockSubSections(); 
            if (typeof hideAllSalesSubSections === 'function') hideAllSalesSubSections();
            
            // Handle modals - EXPLICITLY CLOSE SUBSECTION MODALS
            if (salesOptionsModal) salesOptionsModal.classList.add('hidden');
            if (stockOptionsModal) stockOptionsModal.classList.remove('hidden');
               openModal('stockOptionsModal');
            
            // Hide loan section if it exists
            const loanSection = document.getElementById('loanManagementSection');
            if (loanSection) {
                loanSection.classList.add('hidden');
            }
            
            // Load data
            await loadStockTOSAVE(); 
            
              await renderStock();
            await loadSalesForYear(year);
           
            
        } else {
            showMessageModal(translate('only_admins_modify_settings'));
        }
    } catch (error) {
        console.error('Error in showStockManagement:', error);
        showMessageModal(translate('error_loading_stock_management'));
    }
}


    function filterStock() {
        const searchTerm = searchItems.value.toLowerCase().trim();
        if (searchTerm === '') {
            renderStock(stock);
        } else {
            const filteredItems = stock.filter(item =>
                item.name.toLowerCase().includes(searchTerm)
            );
            renderStock(filteredItems);
        }
    }
async function renderStock() {    
    let searchValue = searchItems.value.trim().toLowerCase();
    let typeValue = stockTypeFilter.value;
    let categoryValue = stockCategoryFilter.value;
    let subcategoryValue = stockSubcategoryFilter.value;
    
    // ========== GET CURRENT USER'S BUSINESS ID ==========
    const currentBusinessId = currentUser?.business_id || businessInfo?.id || null;
    
    // ========== FILTER STOCK: By business + search/filters ==========
    let filteredStock = stock.filter(item => {
        // Multi-tenant: Only show stock for current user's business
        if (currentBusinessId && item.business_id && item.business_id !== currentBusinessId) {
            return false;
        }
        
        let matchesSearch = item.name.toLowerCase().includes(searchValue);
        let matchesType;

        if (typeValue === 'All') {
            matchesType = true;
        } else if (typeValue === 'low-stock') {
            matchesType = item.type === 'product' && item.quantity < 3 && item.hasbeensold === true;
        } else if (typeValue === 'never-sold') {
            matchesType = item.type === 'product' && (item.hasbeensold === false || !item.hasbeensold);
        } else if (typeValue === 'normal-stock') {
            matchesType = item.type === 'product' && item.quantity >= 3;
        } else {
            matchesType = item.type === typeValue;
        }

        let matchesCategory = (categoryValue === 'All') || (item.category === categoryValue);
        let matchesSubcategory = (subcategoryValue === 'All') || (item.subcategory === subcategoryValue);

        return matchesSearch && matchesType && matchesCategory && matchesSubcategory;
    });

    stockTableBody.innerHTML = '';
    let grandTotalValue = 0;
    let overallRowNumber = 0;

    if (filteredStock.length === 0) {
        noItemsMessage.classList.remove('hidden');
        if (noItemsMessage) {
            noItemsMessage.textContent = translate('common.noItemsFound') || 'No items found.';
        }
    } else {
        noItemsMessage.classList.add('hidden');

        const groupedStock = filteredStock.reduce((acc, item) => {
            const category = item.category || '#';
            if (!acc[category]) acc[category] = [];
            acc[category].push(item);
            return acc;
        }, {});

        for (const categoryName in groupedStock) {
            const categoryRow = document.createElement('tr');
            categoryRow.classList.add('font-bold', 'text-gray-800', 'cursor-pointer', 'toggle-category-row');
            categoryRow.dataset.categoryName = categoryName;

            const categoryCell = document.createElement('td');
            categoryCell.colSpan = 10;
            categoryCell.classList.add('px-6', 'py-2', 'category-heading', 'bg-blue-200');
            categoryCell.style.position = 'relative';

            const toggleSpan = document.createElement('span');
            toggleSpan.textContent = '▼ ';
            toggleSpan.classList.add('toggle-icon', 'mr-2', 'transition-transform');
            toggleSpan.style.position = 'absolute';
            toggleSpan.style.left = '16px';
            toggleSpan.style.top = '50%';
            toggleSpan.style.color = 'green';
            toggleSpan.style.transform = 'translateY(-50%)';
            categoryCell.appendChild(toggleSpan);

            const categoryTitleSpan = document.createElement('span');
            categoryTitleSpan.textContent = categoryName;
            categoryTitleSpan.style.display = 'block';
            categoryTitleSpan.style.textAlign = 'center';
            categoryTitleSpan.style.fontWeight = 'bold';
            categoryTitleSpan.style.fontSize = '1.1rem';
            categoryTitleSpan.style.margin = '0 auto';
            categoryTitleSpan.style.pointerEvents = 'none';
            categoryCell.appendChild(categoryTitleSpan);

            categoryRow.appendChild(categoryCell);
            stockTableBody.appendChild(categoryRow);

            categoryRow.addEventListener('click', () => {
                const isHidden = toggleSpan.textContent === '▲ ';
                if (isHidden) {
                    toggleSpan.textContent = '▼ ';
                    toggleSpan.style.color = 'green';
                } else {
                    toggleSpan.textContent = '▲ ';
                    toggleSpan.style.color = 'red';
                }
                const itemRows = document.querySelectorAll(`tr[data-category="${categoryName}"]`);
                itemRows.forEach(row => row.classList.toggle('hidden'));
            });
            
            groupedStock[categoryName].forEach(item => {
                overallRowNumber++;
                const row = document.createElement('tr');
                row.dataset.category = categoryName;

                if (item.type === 'product' && item.quantity < 3 && item.hasbeensold === true) {
                    row.classList.add('low-stock');
                }
                row.classList.add('hover:bg-gray-50');

                row.addEventListener('click', (event) => {
                    if (event.target.tagName === 'BUTTON') return;
                    row.classList.add('row-click-animation');
                    const timeoutId = setTimeout(() => row.classList.remove('row-click-animation'), 30000);
                    showItemDetailsModal(item, row).finally(() => clearTimeout(timeoutId));
                    AdminProgressBar.start();
                });

                const numberCell = document.createElement('td');
                numberCell.classList.add('px-4', 'py-4', 'text-sm', 'text-black-800');
                numberCell.textContent = overallRowNumber;

                const nameCell = document.createElement('td');
                nameCell.classList.add('px-6', 'py-4', 'text-sm', 'font-medium', 'text-black-800');
                nameCell.textContent = item.name;

                const typeCell = document.createElement('td');
                typeCell.classList.add('px-6', 'py-4', 'text-sm', 'text-black-800');
                typeCell.textContent = item.type === 'product' 
                    ? translate('stock.productType') || 'Product' 
                    : translate('stock.serviceType') || 'Service';

                const subcategoryCell = document.createElement('td');
                subcategoryCell.classList.add('px-6', 'py-4', 'text-sm', 'text-black-800');
               subcategoryCell.textContent = item.subcategory && item.subcategory.trim() !== '' ? item.subcategory : '—';

                const quantityCell = document.createElement('td');
                quantityCell.classList.add('px-6', 'py-4', 'text-sm', 'text-black-800');
                if (item.type === 'product' && item.quantity === 0 && item.hasbeensold) {
                    quantityCell.textContent = translate('common.outOfStock') || 'Out of Stock';
                    quantityCell.classList.add('text-red-600', 'font-bold');
                } else {
                    quantityCell.textContent = item.quantity;
                }

                const priceCell = document.createElement('td');
                priceCell.classList.add('px-6', 'py-4', 'text-sm', 'text-black-800');
                priceCell.textContent = item.price ? `${formatCurrency(Math.round(item.price))}` : translate('n_a') || 'N/A';

                const totalPrice = (item.price && item.quantity) ? item.price * item.quantity : 0;
                grandTotalValue += totalPrice;

                const totalPriceCell = document.createElement('td');
                totalPriceCell.classList.add('px-6', 'py-4', 'text-sm', 'font-semibold', 'text-black-800');
                totalPriceCell.textContent = item.price && item.quantity ? `${formatCurrency(Math.round(totalPrice))}` : translate('n_a') || 'N/A';

                const dateAddedCell = document.createElement('td');
                dateAddedCell.classList.add('px-6', 'py-4', 'text-sm', 'text-black-800');
                dateAddedCell.textContent = item.dateAdded || item.date_added || translate('n_a') || 'N/A';
        
                const costPrice = item.costPrice || item.cost_price;
                const margin = calculateProfitMargin(item.price, costPrice);
                const marginCell = document.createElement('td');
                marginCell.classList.add('px-6', 'py-4', 'text-sm', 'font-semibold', 'text-black-800', 'text-center');

                if (margin === null) {
                    marginCell.textContent = '—';
                } else {
                    const roundedMargin = Math.round(margin);
                    marginCell.textContent = `${roundedMargin}%`;
                    marginCell.className = 'px-6 py-4 text-sm font-semibold text-center ' + (
                        roundedMargin < 20 ? 'text-red-600 bg-red-50' :
                        roundedMargin < 50 ? 'text-yellow-600 bg-yellow-50' :
                        'text-green-600 bg-green-50'
                    );
                }

        const actionsCell = document.createElement('td');
        actionsCell.classList.add('px-6', 'py-4', 'text-sm', 'text-gray-500');
        const deleteButton = document.createElement('button');
        deleteButton.textContent = translate('delete') || 'Delete';
        deleteButton.classList.add('bg-red-500', 'hover:bg-red-600', 'text-white', 'font-semibold', 'py-1', 'px-3', 'rounded-md', 'text-xs');
        deleteButton.addEventListener('click', (event) => {
            event.stopPropagation();
            showConfirmationModal(
                `${translate('confirmation.deleteItem') || 'Delete'} "${item.name}"?`,
                () => deleteItem(item.id ?? item.stock_id ?? item.item_id)
            );
        });
        actionsCell.appendChild(deleteButton);
                
                row.appendChild(numberCell);
                row.appendChild(nameCell);
                row.appendChild(typeCell);
                row.appendChild(subcategoryCell);
                row.appendChild(quantityCell);
                row.appendChild(priceCell);
                row.appendChild(totalPriceCell);
                row.appendChild(dateAddedCell);
                row.appendChild(marginCell);
                row.appendChild(actionsCell);
                stockTableBody.appendChild(row);
            });
        }
        
        // Grand total row
        const totalRow = document.createElement('tr');
        totalRow.classList.add('font-bold', 'text-blue-900');
        const labelCell = document.createElement('td');
        labelCell.setAttribute('colspan', '5');
        labelCell.classList.add('px-6', 'py-4', 'text-right');
        labelCell.textContent = translate('stock.grandTotalValue') || 'Grand Total Value:';
        const valueCell = document.createElement('td');
        valueCell.classList.add('px-6', 'py-4', 'font-bold', 'text-blue-900');
        valueCell.textContent = `${formatCurrency(Math.round(grandTotalValue))}`;
        totalRow.appendChild(labelCell);
        totalRow.appendChild(valueCell);
        totalRow.appendChild(document.createElement('td'));
        totalRow.appendChild(document.createElement('td'));
        stockTableBody.appendChild(totalRow);
    }

    updateLowStockAlert();
    updateCategoryFilterOptions();
    updateSubcategoryFilterOptions();
}

    let categoryDropdown = document.getElementById('categoryDropdown');
    if (!categoryDropdown) {
        categoryDropdown = document.createElement('div');
        categoryDropdown.id = 'categoryDropdown';
        categoryDropdown.style.position = 'absolute';
        categoryDropdown.style.background = '#fff';
        categoryDropdown.style.border = '1px solid #ccc';
        categoryDropdown.style.borderRadius = '0.375rem';
        categoryDropdown.style.boxShadow = '0 2px 8px rgba(0,0,0,0.08)';
        categoryDropdown.style.zIndex = '1000';
        categoryDropdown.style.display = 'none';
        categoryDropdown.style.maxHeight = '20px';
        categoryDropdown.style.overflowY = 'auto';
        categoryInput.parentNode.appendChild(categoryDropdown);
        categoryInput.style.position = 'relative';
    }


    function getAllCategories() {
        // Get unique non-empty categories from the already-filtered stock array
        const categories = [...new Set(
            stock
                .map(item => item.category)
                .filter(cat => cat && cat.trim() !== '') // Remove empty, null, undefined
        )].sort(); // Sort alphabetically
        
        console.log('📂 Categories from loaded stock:', categories);
        return categories;
    }
    // 3. Show dropdown on focus or input
    categoryInput.addEventListener('focus', showCategoryDropdown);
    categoryInput.addEventListener('input', showCategoryDropdown);

    function showCategoryDropdown() {
        const categories = getAllCategories();
        const filter = categoryInput.value.toLowerCase();
        const filtered = categories.filter(cat => cat.toLowerCase().includes(filter));
        if (filtered.length === 0) {
            categoryDropdown.style.display = 'none';
            return;
        }
        categoryDropdown.innerHTML = filtered.map(cat =>
            `<div style="padding:8px 12px;cursor:pointer;" class="hover:bg-blue-100" data-value="${cat}">${cat}</div>`
        ).join('');
        // Position dropdown below input
        const rect = categoryInput.getBoundingClientRect();
        categoryDropdown.style.top = (categoryInput.offsetTop + categoryInput.offsetHeight) + 'px';
        categoryDropdown.style.left = categoryInput.offsetLeft + 'px';
        categoryDropdown.style.width = categoryInput.offsetWidth + 'px';
        categoryDropdown.style.maxHeight = '200px'; // Show only 5 items (5 x 40px)
        categoryDropdown.style.overflowY = 'auto';
        categoryDropdown.style.display = 'block';
    }

    // 4. Click on dropdown item
    categoryDropdown.addEventListener('mousedown', function(e) {
        if (e.target && e.target.dataset.value) {
            categoryInput.value = e.target.dataset.value;
            categoryDropdown.style.display = 'none';
        }
    });

    // 5. Hide dropdown when clicking outside
    document.addEventListener('mousedown', function(e) {
        if (!categoryInput.contains(e.target) && !categoryDropdown.contains(e.target)) {
            categoryDropdown.style.display = 'none';
        }
    });
    
    let debounceTimer;

searchItems.addEventListener('input', async () => {
    clearTimeout(debounceTimer);
    
    debounceTimer = setTimeout(async () => {
        await loadStockTOSAVE();
        renderStock();
    }, 300); // 300ms delay
});
async function deleteItem(itemIdentifier) {
    // 1. Role Validation (client-side — server also enforces)
    if (!currentUser || currentUser.role !== 'administrator') {
        showMessageModal(translations[currentLanguage]?.onlyAdminsCanDeleteStockItems || 'Only administrators can delete stock items.');
        return;
    }

    AdminProgressBar.start();

    try {
        const client = getSB();
        if (!client) throw new Error('Database not connected');
        const currentUserId = await getcurrentUserId();
        const currentBusinessId = currentUser?.business_id || businessInfo?.id || await getBusinessId() || null;
        const username = currentUser?.username || 'Unknown';

        // 2. Find the item locally
        const idsMatch = (left, right) =>
            left != null && right != null && String(left) === String(right);
        const belongsToCurrentBusiness = (candidate) =>
            candidate.business_id == null ||
            currentBusinessId == null ||
            idsMatch(candidate.business_id, currentBusinessId);
        const getItemId = (candidate) =>
            candidate.id ?? candidate.stock_id ?? candidate.item_id;

        let item = null;
        if (itemIdentifier != null) {
            item = stock.find(candidate =>
                idsMatch(getItemId(candidate), itemIdentifier) &&
                belongsToCurrentBusiness(candidate)
            );
            if (!item && typeof itemIdentifier === 'string') {
                item = stock.find(candidate =>
                    typeof candidate.name === 'string' &&
                    candidate.name.toLowerCase() === itemIdentifier.toLowerCase() &&
                    belongsToCurrentBusiness(candidate)
                );
            }
        }

        if (!item) throw new Error(`Item not found in your stock.`);

        const itemName = item.name;
        const itemId = getItemId(item);
        if (itemId == null) throw new Error('Item ID is missing; cannot delete this stock item.');

        // 3. Ask user to type the exact item name (client-side UX check)
        const confirmName = await promptAsync({
            title: "Confirm deletion",
            message: `To confirm deletion, please type the exact item name:\n\n"${itemName}"`,
            placeholder: itemName,
            okText: "Delete",
            cancelText: "Cancel",
            validate: (value) => {
                if (value.trim() !== itemName) {
                    return "Item name does not match. Deletion cancelled.";
                }
                return null;
            },
        });

        if (confirmName === null) {
            AdminProgressBar.complete();
            return;
        }

        // 4. Ask for the admin's password (verify via auth edge function)
        const passwordVerified = await new Promise((resolve) => {
            showPasswordPrompt(
                "Security Check: Enter your password to delete this item",
                async (pwd) => {
                    if (!pwd) return resolve(false);
                    try {
                        const res = await fetch(`${window.ENV.MYSHOPSUPABASE_URL}/functions/v1/auth-login`, {
                            method: 'POST',
                            headers: {
                                'Content-Type': 'application/json',
                                'Authorization': `Bearer ${window.ENV.MYSHOPSUPABASE_ANON_KEY}`
                            },
                            body: JSON.stringify({
                                action: 'verify_password',
                                username: currentUser.username,
                                password: pwd,
                                sessionToken: localStorage.getItem('sessionToken')
                            })
                        });
                        const data = await res.json();
                        resolve(data.success === true);
                    } catch (e) {
                        console.error('Password verification failed:', e);
                        resolve(false);
                    }
                },
                () => resolve(false)
            );
        });

        if (!passwordVerified) {
            throw new Error("Incorrect password. Deletion cancelled.");
        }

        // 5. 🔒 NEW: Use the stock-delete edge function with a one-time token
        const sessionToken = localStorage.getItem('sessionToken');
        const deviceFingerprint = await getDeviceFingerprint();

        // 5a. Issue the token
        const issueRes = await fetch(`${window.ENV.MYSHOPSUPABASE_URL}/functions/v1/stock-delete`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${window.ENV.MYSHOPSUPABASE_ANON_KEY}`
            },
            body: JSON.stringify({
                action: 'issue',
                sessionToken,
                deviceFingerprint,
                itemId
            })
        });
        const issueData = await issueRes.json();
        if (!issueRes.ok || !issueData.success || !issueData.deleteToken) {
            throw new Error(issueData.error || 'Could not get deletion token');
        }

        // 5b. Confirm with the token
        const confirmRes = await fetch(`${window.ENV.MYSHOPSUPABASE_URL}/functions/v1/stock-delete`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${window.ENV.MYSHOPSUPABASE_ANON_KEY}`
            },
            body: JSON.stringify({
                action: 'confirm',
                sessionToken,
                deviceFingerprint,
                itemId,
                deleteToken: issueData.deleteToken
            })
        });
        const confirmData = await confirmRes.json();
        if (!confirmRes.ok || !confirmData.success) {
            throw new Error(confirmData.error || 'Delete failed');
        }

        // 6. Success message
        showMessageModal(`"${itemName}" ${translations[currentLanguage]?.deletedFromStock || 'has been deleted from stock.'}`);

        // 7. Refresh UI
        if (typeof loadStock === 'function') await loadStock();
        if (typeof loadStockHistory === 'function') await loadStockHistory();
        if (typeof renderStock === 'function') await renderStock();

    } catch (error) {
        console.error('❌ Error deleting item:', error);
        AdminProgressBar.complete();
        showMessageModal(error.message || (translations[currentLanguage]?.failedToDeleteItem || 'Failed to delete item.'));
    } finally {
        AdminProgressBar.complete();
    }
}

   function updateSubcategoryFilterOptions() {
        const subcategories = [...new Set(
            stock
                .map(item => item.subcategory)
                .filter(Boolean) 
        )].sort();
        const select = document.getElementById('stockSubcategoryFilter');
        if (!select) return;
        select.innerHTML = '<option value="All">All Subcategories</option>';
        subcategories.forEach(sc => {
            const opt = document.createElement('option');
            opt.value = sc;
            opt.textContent = sc;
            select.appendChild(opt);
        });
    }
