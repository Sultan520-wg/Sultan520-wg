<x-layouts::admin>
    <div class="reservation-form">
        <div class="form-subtitle">ADMIN</div>
        <div class="form-title">Dashboard</div>
        <div class="form-desc">Overzicht van jouw camping en reserveringen.</div>

        <div style="display:flex; gap:20px; margin-top:30px;">

            <div style="
                flex:1;
                background:#273d3a;
                padding:20px;
                border-radius:12px;
                color:white;
            ">
                <h3 style="margin:0 0 10px 0;">Totaal reserveringen</h3>
                <p style="font-size:32px; font-weight:bold;">{{ $totalReservations }}</p>
            </div>

            <div style="
                flex:1;
                background:#273d3a;
                padding:20px;
                border-radius:12px;
                color:white;
            ">
                <h3 style="margin:0 0 10px 0;">Totaal plekken</h3>
                <p style="font-size:32px; font-weight:bold;">{{ $totalPlaces }}</p>
            </div>

            <div style="
                flex:1;
                background:#273d3a;
                padding:20px;
                border-radius:12px;
                color:white;
            ">
                <h3 style="margin:0 0 10px 0;">Beschikbare plekken</h3>
                <p style="font-size:32px; font-weight:bold;">{{ $availablePlaces }}</p>
            </div>

        </div>

        <div style="margin-top:40px;">
            <a href="/admin/reservations" class="submit-btn" style="display:block; text-align:center;">
                Bekijk alle reserveringen
            </a>
        </div>
    </div>
</x-layouts::admin>
