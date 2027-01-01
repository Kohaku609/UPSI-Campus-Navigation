/// Identiti kampus yang sama digunakan oleh direktori, peta dan laluan.
enum Campus {
  ksajs(
    'KSAJS',
    'Lama',
    'Kampus Sultan Abdul Jalil Shah',
    'Tanjong Malim, Perak',
  ),
  ksas(
    'KSAS',
    'Baru',
    'Kampus Sultan Azlan Shah',
    'Proton City, Tanjong Malim, Perak',
  );

  const Campus(this.code, this.label, this.title, this.address);
  final String code, label, title, address;
}
