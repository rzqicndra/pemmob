<?php
use App\Models\{User,JadwalDonor,LokasiDonor};
use App\Filament\Admin\Resources\{PendaftaranDonorResource,PermintaanDarahResource};
use App\Services\{LayananPendaftaranDonor,LayananPermintaanDarah};
use Illuminate\Support\Facades\{Auth,DB,Hash};
use Spatie\Permission\Models\Role;
$root = getenv('LARAVEL_ROOT');
require "$root/vendor/autoload.php";
$app = require "$root/bootstrap/app.php";
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
if (DB::connection()->getDatabaseName() !== 'donor_qa_website' || !app()->environment('testing')) exit(90);
[$script,$action,$tag] = $argv;
$email="staf-$tag@example.test";
if ($action === 'setup') {
    foreach (['donor','pemohon_donor','petugas','super_admin'] as $role) Role::findOrCreate($role,'web');
    $staff=User::forceCreate(['name'=>'Petugas uji','email'=>$email,'email_verified_at'=>now(),'password'=>bin2hex(random_bytes(20)), 'status'=>'active']);
    $staff->assignRole('super_admin');
    $staff->givePermissionTo(Spatie\Permission\Models\Permission::findOrCreate('view_permintaan::darah','web'));
    $loc=LokasiDonor::create(['nama'=>'Unit Uji Integrasi','slug'=>'lokasi-'.$tag,'alamat'=>'Alamat uji','kota'=>'Tangerang','provinsi'=>'Banten','aktif'=>true,'dibuat_oleh'=>$staff->id]);
    $event=JadwalDonor::create(['judul'=>'Agenda '.$tag,'kode_jadwal'=>'J-'.$tag,'lokasi_donor_id'=>$loc->id,'mulai_pada'=>now()->addDays(2),'selesai_pada'=>now()->addDays(2)->addHours(3),'pendaftaran_dibuka_pada'=>now()->subDay(),'pendaftaran_ditutup_pada'=>now()->addDay(),'kuota'=>3,'status'=>'published','dibuat_oleh'=>$staff->id]);
    echo json_encode(['id'=>$event->id]);exit;
}
$staff=User::where('email',$email)->firstOrFail();Auth::login($staff);
Filament\Facades\Filament::setCurrentPanel(Filament\Facades\Filament::getPanel('admin'));
switch($action) {
case 'jadwal_flutter':
    $event=JadwalDonor::where('kode_jadwal','J-'.$tag)->firstOrFail()->replicate();
    $event->judul='Flutter '.$tag; $event->kode_jadwal='F-'.$tag; $event->save();
    echo json_encode(['id'=>$event->id]);break;
case 'pendaftaran':
    $row=PendaftaranDonorResource::getEloquentQuery()->where('nomor_pendaftaran',$argv[3])->firstOrFail();
    if($row->status->value!=='pending' || $row->pendonor->email!=="donor-$tag@example.test" || !$row->jawaban_skrining['sehat_hari_ini']) exit(2);
    echo json_encode(['status'=>app(LayananPendaftaranDonor::class)->setujui($row,$staff->id)->status->value]);break;
case 'institusi':
    $user=User::where('email',"rs-$tag@example.test")->firstOrFail();
    if(!Hash::check(getenv('QA_PWD'),$user->password)) exit(3);
    $user->profilRumahSakit->update(['status_verifikasi'=>'approved','diverifikasi_oleh'=>$staff->id,'diverifikasi_pada'=>now()]);echo '{}';break;
case 'pengajuan':
    $row=PermintaanDarahResource::getEloquentQuery()->where('nomor_permintaan',$argv[3])->firstOrFail();
    if(!$row->memiliki_lampiran_mobile || (int)$row->rumahSakit->pengguna_id!==(int)User::where('email',"rs-$tag@example.test")->firstOrFail()->id) exit(4);
    echo json_encode(['status'=>app(LayananPermintaanDarah::class)->tandaiDitinjau($row,$staff->id)->status->value]);break;
case 'file':
case 'file_donor':
    if ($action === 'file_donor') Auth::login(User::where('email',"donor-$tag@example.test")->firstOrFail());
    $row=PermintaanDarahResource::getEloquentQuery()->where('nomor_permintaan',$argv[3])->firstOrFail();
    $request=Illuminate\Http\Request::create(route('mobile.pengajuan.lampiran',$row),'GET');
    $response=$app->make(Illuminate\Contracts\Http\Kernel::class)->handle($request);
    echo json_encode(['status'=>$response->getStatusCode(),'mime'=>$response->headers->get('Content-Type')]);break;
}
