<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ProductController;
use App\Http\Controllers\Api\TransactionController;
use App\Http\Controllers\Api\ReceiptController;
use App\Http\Controllers\Api\QrVerificationController;
use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\SupportController;
use App\Http\Controllers\Api\UserController;
use App\Http\Controllers\Api\FavouriteController;
use App\Http\Controllers\Api\FaqController;

/*
|--------------------------------------------------------------------------
| Public Routes
|--------------------------------------------------------------------------
*/

Route::get('/health', fn () => response()->json(['status' => 'ok']));

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

Route::post('/forgot-password', [AuthController::class, 'forgotPassword']);
Route::post('/reset-password', [AuthController::class, 'resetPassword']);

Route::get('/products', [ProductController::class, 'index']);
Route::get('/products/{id}', [ProductController::class, 'show']);
Route::get('/products/barcode/{barcode}', [ProductController::class, 'findByBarcode']);

/*
|--------------------------------------------------------------------------
| Protected Routes
|--------------------------------------------------------------------------
*/

Route::middleware('auth:sanctum')->group(function () {

    Route::post('/logout', [AuthController::class, 'logout']);

    // Profile
    Route::get('/me', [UserController::class, 'me']);
    Route::put('/profile', [UserController::class, 'updateProfile']);

    // Customer analytics
    Route::get('/customer/analytics', [UserController::class, 'analytics']);

    // Customer: Favourites
    Route::get('/favourites', [FavouriteController::class, 'index']);
    Route::post('/favourites/toggle', [FavouriteController::class, 'toggle']);

    // Customer: checkout + orders
    Route::post('/checkout', [TransactionController::class, 'checkout']);
    Route::get('/transactions/{transactionId}', [TransactionController::class, 'show']);
    Route::get('/users/{userId}/transactions', [TransactionController::class, 'userHistory']);

    Route::get('/receipts/transaction/{transactionId}', [ReceiptController::class, 'byTransaction']);
    Route::get('/receipts/qr/{qrToken}', [ReceiptController::class, 'byQrToken']);

    // Admin
    Route::get('/admin/dashboard', [AdminController::class, 'dashboard']);
    Route::get('/admin/analytics', [AdminController::class, 'analytics']);

    // Admin: Products
    Route::get('/admin/products', [AdminController::class, 'listProducts']);
    Route::post('/admin/products', [AdminController::class, 'createProduct']);
    Route::put('/admin/products/{id}', [AdminController::class, 'updateProduct']);
    Route::delete('/admin/products/{id}', [AdminController::class, 'deleteProduct']);
    Route::patch('/admin/products/{id}/inventory', [AdminController::class, 'updateInventoryAndPrice']);
    Route::post('/admin/products/{id}/image', [AdminController::class, 'uploadProductImage']);

    // Admin: Verify QR
    Route::post('/verify-qr', [QrVerificationController::class, 'verify']);
    Route::get('/admin/verify/qr/{qrToken}', [QrVerificationController::class, 'preview']);
    Route::get('/admin/qr-verifications', [QrVerificationController::class, 'history']);

    // Admin: Sales Monitoring
    Route::get('/admin/sales/summary', [AdminController::class, 'salesSummary']);
    Route::get('/admin/sales/records', [AdminController::class, 'salesRecords']);
    Route::get('/admin/transactions/monitor', [AdminController::class, 'monitorTransactions']);

    // Support Tickets
    Route::get('/support/tickets', [SupportController::class, 'myTickets']);
    Route::post('/support/tickets', [SupportController::class, 'createTicket']);

    Route::get('/admin/support/tickets', [SupportController::class, 'listTickets']);
    Route::get('/admin/support/tickets/{id}', [SupportController::class, 'showTicket']);
    Route::patch('/admin/support/tickets/{id}/assign', [SupportController::class, 'assignTicket']);
    Route::patch('/admin/support/tickets/{id}/status', [SupportController::class, 'updateStatus']);

    // Chat
    Route::get('/support/tickets/{id}/messages', [SupportController::class, 'messages']);
    Route::post('/support/tickets/{id}/messages', [SupportController::class, 'sendMessage']);

    // FAQ
    Route::get('/faqs', [FaqController::class, 'index']);
    Route::get('/admin/faqs', [FaqController::class, 'adminList']);
    Route::post('/admin/faqs', [FaqController::class, 'store']);
    Route::put('/admin/faqs/{id}', [FaqController::class, 'update']);
    Route::delete('/admin/faqs/{id}', [FaqController::class, 'destroy']);
});
