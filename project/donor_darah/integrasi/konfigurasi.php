<?php
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

$root = getenv('LARAVEL_ROOT') ?: '/var/www/html';
require "$root/vendor/autoload.php";
$app = require "$root/bootstrap/app.php";
$app->make(Kernel::class)->bootstrap();
$config = DB::connection()->getConfig();
if (!in_array($config['driver'], ['mysql','mariadb'], true) || !empty($config['unix_socket'])) {
    throw new RuntimeException('Gunakan koneksi TCP ke MariaDB website.');
}
foreach (['users','jadwal_donor','pendaftaran_donor','permintaan_darah','kantong_darah'] as $table) {
    if (!Schema::hasTable($table)) throw new RuntimeException("Tabel website $table belum tersedia.");
}
if (DB::table('roles')->where('guard_name','web')->whereIn('name',['donor','pemohon_donor'])->count() !== 2)
    throw new RuntimeException('Peran donor dan pemohon_donor belum tersedia.');
$host = $config['host'];
if (in_array($host,['127.0.0.1','::1','localhost'],true)) throw new RuntimeException('Gunakan nama layanan database Docker pada konfigurasi Laravel.');
if (filter_var($host,FILTER_VALIDATE_IP,FILTER_FLAG_IPV6)) $host="[$host]";
if (!preg_match('/^[a-zA-Z0-9.:_\[\]-]+$/D',$host)) throw new RuntimeException('Nama host database tidak valid.');
$hash = config('hashing.driver', 'bcrypt');
if (!in_array($hash,['bcrypt','argon','argon2id'],true)) throw new RuntimeException('Driver hash website belum didukung.');
printf("DATABASE_URL=mysql+pymysql://%s:%s@%s:%d/%s?charset=utf8mb4\n",rawurlencode($config['username']),rawurlencode((string)$config['password']),$host,$config['port'],rawurlencode($config['database']));
printf("WEBSITE_HASH_DRIVER=%s\nDATA_TIMEZONE=%s\nDONOR_DATA_MODE=website\nMOBILE_MAIL_MODE=laravel\n",$hash==='bcrypt'?'bcrypt':'argon2id',config('app.timezone'));
$googleId = trim((string) config('services.google.client_id', ''));
if (preg_match('/^[A-Za-z0-9_-]+\.apps\.googleusercontent\.com$/D', $googleId)) {
    printf("WEBSITE_GOOGLE_WEB_CLIENT_ID=%s\n", $googleId);
}
file_put_contents('php://stderr',"Website terdeteksi. Mailer Laravel: ".config('mail.default').".\n");
