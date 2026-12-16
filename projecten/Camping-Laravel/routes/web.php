<?php
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\AdminController;
use App\Http\Controllers\DashboardController;
use App\Http\Controllers\ReservationController;
use App\Http\Controllers\AdminReservationController;

Route::view('/', 'partials.make-reservation')->name('home');

// Publieke reserveringspagina
Route::view('/reservations', 'partials.make-reservation')->name('reservations');
Route::view('/bedankt', 'bedank')->name('reservations.thanks');

// Reservering opslaan
Route::post('/reservations', [ReservationController::class, 'store'])
->name('reservations.store');

// Admin + dashboard (alleen ingelogd)
Route::middleware(['auth','verified'])->group(function () {
    Route::get("/admin", [AdminController::class, 'index']);

Route::get('/admin/reservations', [AdminReservationController::class, 'index'])
->name('admin.reservations');

Route::get('/admin/reservations/{reservation}/edit', [AdminReservationController::class, 'edit'])
->name('admin.reservations.edit');

Route::put('/admin/reservations/{reservation}', [AdminReservationController::class, 'update'])
->name('admin.reservations.update');

Route::delete('/admin/reservations/{reservation}', [AdminReservationController::class, 'destroy'])
->name('admin.reservations.destroy');

Route::get('/dashboard', [DashboardController::class, 'index'])
->name('dashboard');
});
