DU LIEU IOC LAO CAI de nap vao may UAT - xuat tu may 18 (42.96.42.18) luc 26/11/2026 20:06
PostgreSQL 18.6. Ban ung dung dang chay:
ioc-laocai-api = docker.io/library/ioc-laocai-api:20261126-1905-3500d9e4
ioc-laocai-web = docker.io/library/ioc-laocai-web:20261126-1912-f1cbf550

TEP TRONG GOI
  ioc_laocai.dump    pg_dump -Fc toan bo CSDL ioc_laocai (moi schema).
  vai-tro.sql        vai tro PostgreSQL, KHONG kem mat khau.
  tep.tgz            kho tep dinh kem (volume ioc-api-tep, gan o /var/lib/ioc/tep; chu 0:0).
  khoa-giai-ma.tgz   khoa Data Protection (volume ioc-api-keys, gan o /app/keys; chu 1654:1654) de giai ma CCCD va
                     mat khau cau hinh. KHONG co jwt.pem: UAT tu sinh khoa dang nhap moi khi khoi dong.
  so-dong.tsv        so bang, so dong luc xuat de doi chieu.   SHA256SUMS: sha256sum -c SHA256SUMS

KHONG CO TRONG GOI
  Bien moi truong / Secret (chuoi ket noi, SSO, khoa tich hop): UAT dat rieng.
  CSDL de_an_xhcn (ung dung De an XHCN rieng), Keycloak, Superset.

TRUOC KHI CHAY API TREN UAT (tranh UAT dong bo / ghi sang he thong that)
  - Dat OrgSync__Enabled=false; KHONG chep OrgSync__*, bi mat tich hop cua may that.
  - Chay sau khi nap CSDL (tat SSO dang tro ve may that, bo ket noi CSDL ngoai):
      update public.platform_setting set value = 'false' where key like 'sso%.enabled';
    va xem bang public.report_datasource, public.report_form_target (co dong nao tro ve may that thi xoa).

NAP VAO UAT (PostgreSQL 18 tro len, dung API/Web truoc khi nap)
  1. psql -U postgres -d postgres -f vai-tro.sql
     (bao "role postgres already exists" thi bo qua)
  2. Dat mat khau cho vai tro, khop voi chuoi ket noi cua UAT:
      alter role ioc_app password '...';  alter role ioc_migrate password '...';
  3. pg_restore -U postgres -d postgres --clean --if-exists --create ioc_laocai.dump
  4. Giai nen vao dung volume, giu chu so huu:
      tar -xzpf tep.tgz --numeric-owner -C <thu muc volume ioc-api-tep>
      tar -xzpf khoa-giai-ma.tgz --numeric-owner -C <thu muc volume ioc-api-keys>
  5. Chay 2 cau lenh o muc "TRUOC KHI CHAY API", roi bat API (cung ban hoac moi hon ban o tren) va Web.

  Tren k3s giong may 18: them truoc lenh psql / pg_restore
      k3s kubectl -n ioc exec -i ioc-laocai-postgres-0 --
  va dua tep vao bang "<" (vi du: ... pg_restore -U postgres -d postgres --clean --if-exists --create < ioc_laocai.dump).

CHUA DU LIEU THAT (tai khoan, so dien thoai, CCCD ma hoa, khoa giai ma): giu kin, xoa ban tam sau khi nap.
