</main>

<footer class="footer mt-auto py-3 bg-light border-top">
    <div class="container-fluid px-4">
        <div class="d-flex justify-content-between align-items-center">
            <span class="text-muted small">
                &copy; <?= date('Y') ?> <?= APP_NAME ?> v<?= APP_VER ?>
            </span>
            <span class="text-muted small">
                <i class="bi bi-database me-1"></i><?= DB_NAME ?>
            </span>
        </div>
    </div>
</footer>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.3/dist/chart.umd.min.js"></script>
<?php if (!empty($page_scripts)) echo $page_scripts; ?>
</body>
</html>
