cd /github/home
apt update
apt install -y cmake git libbrotli-dev libmaxminddb-dev libzstd-dev wget
wget -qO /etc/apt/trusted.gpg.d/nginx_signing.asc https://nginx.org/keys/nginx_signing.key
echo deb-src https://nginx.org/packages/mainline/debian trixie nginx >> /etc/apt/sources.list
echo -e 'Package: *\nPin: origin nginx.org\nPin: release o=nginx\nPin-Priority: 900' > /etc/apt/preferences.d/99nginx
apt update
apt build-dep -y nginx
apt source nginx
cd nginx-*
mkdir -p debian/modules
cd debian/modules
module_dir=$(pwd)
LATEST_V4=$(git ls-remote --tags --refs https://github.com/openssl/openssl 'refs/tags/openssl-4.*' | awk -F/ '{print $3}' | grep -E '^openssl-4\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1)
git clone --depth 1 --branch "$LATEST_V4" https://github.com/openssl/openssl
git clone --depth 1 --branch stable https://github.com/zlib-ng/zlib-ng
mkdir -p zlib-ng-install
cd zlib-ng
CFLAGS="-fPIC -O2" ./configure --zlib-compat --static --prefix=$module_dir/zlib-ng-install
make -j$(nproc)
make install
cd ..
git clone --depth 1 https://github.com/tokers/zstd-nginx-module
git clone --depth 1 --recursive https://github.com/google/ngx_brotli
mkdir -p ngx_brotli/deps/brotli/out
cd ngx_brotli/deps/brotli/out
cmake -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_PREFIX=installed ..
cmake --build . --config Release --target brotlienc
cd ../../../..
git clone --depth 1 https://github.com/leev/ngx_http_geoip2_module
git clone --depth 1 https://github.com/openresty/headers-more-nginx-module
cd ..
sed -i "s|^export DEB_CFLAGS_MAINT_APPEND=.*|& -march=x86-64-v3 -O2 -fno-strict-aliasing -Wno-error|" rules
sed -i "s|^export DEB_LDFLAGS_MAINT_APPEND=.*|export DEB_LDFLAGS_MAINT_APPEND=-Wl,--as-needed|" rules
sed -i "s|--with-cc-opt=\"\$(CFLAGS)\"|--with-cc-opt=\"-I$module_dir/zlib-ng-install/include \$(CFLAGS)\"|g" rules
sed -i "s|--with-ld-opt=\"\$(LDFLAGS)\"|--with-ld-opt=\"-L$module_dir/zlib-ng-install/lib \$(LDFLAGS) -Wl,--push-state,--no-as-needed -lbrotlienc -lbrotlidec -lzstd -Wl,--pop-state\"|g" rules
sed -i "s|--user=nginx --group=nginx|--user=www-data --group=www-data --with-openssl=\$(CURDIR)/debian/modules/openssl --with-openssl-opt=\"enable-brotli enable-ec_nistp_64_gcc_128 enable-ktls enable-zlib enable-zstd no-module no-tests -fPIC -march=x86-64-v3 -O2 --with-zlib-include=$module_dir/zlib-ng-install/include --with-zlib-lib=$module_dir/zlib-ng-install/lib\" --add-module=\$(CURDIR)/debian/modules/zstd-nginx-module --add-module=\$(CURDIR)/debian/modules/ngx_brotli --add-module=\$(CURDIR)/debian/modules/ngx_http_geoip2_module --add-module=\$(CURDIR)/debian/modules/headers-more-nginx-module|g" rules
cd ..
DEB_BUILD_OPTIONS="parallel=$(nproc)" dpkg-buildpackage -b
cd ..
cp -fr nginx_*.deb nginx.deb
hash=$(sha256sum nginx.deb | awk '{print $1}')
patch=$(cat /github/workspace/patch)
minor=$(cat /github/workspace/minor)
if [[ $hash != $(cat /github/workspace/hash) ]]; then
  echo $hash > /github/workspace/hash
  if [[ $GITHUB_EVENT_NAME == push ]]; then
    patch=0
    minor=$(($(cat /github/workspace/minor)+1))
    echo $minor > /github/workspace/minor
  else
    patch=$(($(cat /github/workspace/patch)+1))
  fi
  echo $patch > /github/workspace/patch
  change=1
fi
echo -e "hash=$hash\npatch=$patch\nminor=$minor\nchange=$change" >> $GITHUB_ENV
