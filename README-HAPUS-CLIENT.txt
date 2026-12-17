FITUR HAPUS CLIENT

1. Tombol Hapus ditampilkan hanya untuk akun dengan role super_admin aktif.
2. Penghapusan dilakukan melalui fungsi database delete_client_if_unused.
3. Client hanya dapat dihapus jika belum memiliki konsultasi dan belum memiliki activity log.
4. Client yang memiliki riwayat tidak dihapus agar konsultasi, pembayaran, dokumen, dan audit trail tetap aman. Gunakan tombol Nonaktifkan.

PENTING:
Sebelum deploy, jalankan SETUP-HAPUS-CLIENT.sql satu kali di Supabase > SQL Editor.
Setelah itu upload seluruh isi folder proyek ke GitHub dan tunggu Vercel selesai deploy.
