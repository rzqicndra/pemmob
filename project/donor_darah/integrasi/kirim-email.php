<?php
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;

$root = getenv('LARAVEL_ROOT') ?: '/var/www/html';
require "$root/vendor/autoload.php";
$app = require "$root/bootstrap/app.php";
$app->make(Kernel::class)->bootstrap();
$key = base64_decode(getenv('MOBILE_MAIL_KEY') ?: '', true);
if (!is_string($key) || strlen($key) !== 32) throw new RuntimeException('Kunci email tidak valid.');

function deliver(string $key): bool {
    $now = gmdate('Y-m-d H:i:s');
    $job = DB::transaction(function () use ($now) {
        DB::table('mobile_mail_outbox')->where('expires_at','<=',$now)->delete();
        $job = DB::table('mobile_mail_outbox')->where('available_at','<=',$now)->orderBy('available_at')->lockForUpdate()->first();
        if ($job) DB::table('mobile_mail_outbox')->where('key_id',$job->key_id)->update(['available_at'=>gmdate('Y-m-d H:i:s',time()+90)]);
        return $job;
    });
    if (!$job) return false;
    $current = DB::table('mobile_challenges')->where('key_id',$job->key_id)->where('digest',$job->digest)
        ->where('tries','<',5)->where('expires_at','>',$now)->exists();
    if ($current) {
        $b=$job->payload;
        $payload=openssl_decrypt(substr($b,12,-16),'aes-256-gcm',$key,OPENSSL_RAW_DATA,substr($b,0,12),substr($b,-16),$job->key_id);
        if ($payload === false) throw new RuntimeException('Pesan tidak dapat dibuka.');
        [$email,$purpose,$code]=json_decode($payload,true,flags:JSON_THROW_ON_ERROR);
        $title=$purpose==='verify'?'Verifikasi akun Donor Darah':'Pemulihan akun Donor Darah';
        Mail::raw("Kode Anda $code. Berlaku 10 menit sejak diminta. Jangan bagikan kepada orang lain.",
            fn($message)=>$message->to($email)->subject($title));
    }
    DB::table('mobile_mail_outbox')->where('key_id',$job->key_id)->where('digest',$job->digest)->delete();
    return true;
}
$once=in_array('--once',$argv,true);
do {
    try {
        if (!deliver($key) && !$once) sleep(3);
    } catch (Throwable $e) {
        fwrite(STDERR,"Pengiriman tertunda. Periksa database dan mailer Laravel.\n");
        if ($once) exit(1);
        sleep(5);
    }
} while (!$once);
