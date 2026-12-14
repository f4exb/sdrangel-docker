FROM arm64v8/ubuntu:22.04 AS base
ARG uid

ENV DEBIAN_FRONTEND=noninteractive

# Create a user with sudo rights
RUN apt-get update && apt-get -y install sudo
RUN useradd -m sdr -u ${uid} && echo "sdr:sdr" | chpasswd \
   && adduser sdr sudo \
   && usermod -a -G audio,dialout,plugdev sdr\
   && sudo usermod --shell /bin/bash sdr
RUN echo '%sudo ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers
USER sdr

# Configure tzdata manually before anything else
ENV TZONE=Europe/Paris
RUN sudo ln -fs /usr/share/zoneinfo/$TZONE /etc/localtime \
    && sudo apt-get update && sudo apt-get -y install tzdata

# Some essentials
RUN sudo apt-get update && sudo apt-get -y install \
    vim \
    iputils-ping \
    traceroute \
    iproute2 \
    nmap \
    net-tools \
    openssh-server \
    python3-requests \
    python3-flask

# Install base build packages dependencies - step 1
RUN sudo apt-get update && sudo apt-get -y install \
    git \
    cmake \
    g++ \
    pkg-config \
    autoconf \
    automake \
    libtool \
    libfftw3-dev \
    libusb-1.0-0-dev \
    wget \
    libusb-dev \
    libhidapi-dev

# Install base build packages dependencies - Qt5
RUN sudo apt-get update && sudo apt-get -y install \
    qtbase5-dev \
    qtchooser \
    libqt5multimedia5-plugins \
    qtmultimedia5-dev \
    libqt5websockets5-dev
RUN sudo apt-get update && sudo DEBIAN_FRONTEND=noninteractive apt-get -y install \
    libqt5opengl5-dev \
    libqt5quick5 \
    qml-module-qtlocation \
    qml-module-qtpositioning \
    qml-module-qtquick-window2 \
    qml-module-qtquick-dialogs \
    qml-module-qtquick-controls \
    qml-module-qtquick-controls2 \
    qml-module-qtquick-layouts \
    libqt5serialport5-dev \
    libqt5charts5-dev \
    qtdeclarative5-dev \
    qtpositioning5-dev \
    qtlocation5-dev \
    libqt5texttospeech5-dev \
    libqt5gamepad5-dev \
    qtwebengine5-dev \
    qtbase5-private-dev \
    libqt5svg5-dev \
    libqt5webchannel5-dev

# Install base build packages dependencies - Boost
RUN sudo apt-get update && sudo apt-get -y install \
    libpython3-dev
RUN sudo apt-get update && sudo apt-get -y install \
    librdmacm1
RUN sudo apt-get update && sudo apt-get -y install \
    libboost-all-dev

# Install base build packages dependencies - the rest
RUN sudo apt-get update && sudo apt-get -y install \
    libasound2-dev \
    pulseaudio \
    libopencv-dev \
    libxml2-dev \
    bison \
    flex \
    ffmpeg \
    libavcodec-dev \
    libavformat-dev \
    libavfilter-dev \
    libopus-dev \
    libfaad-dev \
    libflac-dev \
    zlib1g-dev \
    libssl-dev \
    libhamlib-dev \
    libunwind-dev

# Install compiled libraries dependencies
# APTdec (its decoder program too, not only the library)
RUN sudo apt-get update && sudo apt-get -y install \
    libpng-dev \
    libsndfile1-dev
# Codec2
RUN sudo apt-get update && sudo apt-get -y install libspeexdsp-dev \
    libsamplerate0-dev
# Perseus
RUN sudo apt-get update && sudo apt-get -y install xxd
# XTRX (f4exb), UHD
RUN sudo apt-get update && sudo apt-get -y install \
    python3 python3-cheetah \
    python3-mako
# PlutoSDR (libiio)
RUN sudo apt-get update && sudo apt-get -y install libaio-dev
# BladeRF
RUN sudo apt-get update && sudo apt-get -y install \
    libcurl4-openssl-dev \
    libncurses-dev
# SoapySDR remote
RUN sudo apt-get update && sudo apt-get -y install \
    libavahi-client-dev \
    libavahi-common-dev

# Prepare buiid and install environment
RUN sudo mkdir /opt/build /opt/install \
    && sudo chown sdr:sdr /opt/build /opt/install

# Clone repositories sequentially
FROM base AS base_clones
WORKDIR /opt/build
#   APTdec
RUN git clone --depth 1 -b libaptdec https://github.com/srcejon/aptdec.git \
    && cd aptdec \
    && git submodule init \
    && git submodule update --depth 1 \
    && cd ..
#   CM256cc
RUN git clone --depth 1 -b v1.1.2 https://github.com/f4exb/cm256cc.git
#   MBEVocoder (DSD voice)
RUN git clone --depth 1 -b v3.0.0 https://github.com/srcejon/mbevocoder.git
#   VocosCodec (Angel61 V1 voice codec)
RUN git clone --depth 1 -b v1 https://github.com/srcejon/vocoscodec.git
#   SerialDV
RUN git clone --depth 1 -b v1.1.5 https://github.com/f4exb/serialDV.git
#   Codec2
RUN git clone --depth 1 -b 1.2.0 https://github.com/drowe67/codec2.git
#   libsigmf
RUN git clone --depth 1 -b new-namespaces https://github.com/f4exb/libsigmf.git \
    && cd libsigmf \
    && git submodule init \
    && git submodule update --depth 1 \
    && cd ..
#   SGP4
RUN git clone --depth 1 https://github.com/dnwrnr/sgp4.git
#   CSPICE
RUN git clone --depth 1 -b msvc https://github.com/srcejon/cspice-cmake.git
#   GGMorse
RUN git clone --depth 1 https://github.com/f4exb/ggmorse.git
#   Inmarsat C
RUN git clone --depth 1 -b msvc https://github.com/srcejon/inmarsatc.git
#   libacars
RUN git clone --depth 1 -b v2.2.1 https://github.com/szpajder/libacars.git
#   FDK AAC (DRM)
RUN git clone --depth 1 -b v2.0.3 https://github.com/mstorsjo/fdk-aac.git
#   RNNoise
RUN git clone --depth 1 https://github.com/xiph/rnnoise.git
#   libre (SIP of the Cellular feature)
RUN git clone --depth 1 -b v4.13.0 https://github.com/baresip/re.git libre
#   Airspy
RUN git clone --depth 1 -b v1.0.10 https://github.com/airspy/airspyone_host.git libairspy
#   RTL-SDR
RUN git clone --depth 1 -b v2.0.3 https://github.com/osmocom/rtl-sdr.git librtlsdr
#   PlutoSDR (libiio)
RUN git clone --depth 1 -b v0.26 https://github.com/analogdevicesinc/libiio.git
#   BladeRF
RUN git clone --depth 1 -b 2025.10 https://github.com/Nuand/bladeRF.git \
    && cd bladeRF \
    && git submodule init \
    && git submodule update --depth 1
#   HackRF
RUN git clone --depth 1 -b v2026.01.3 https://github.com/greatscottgadgets/hackrf.git
#   LimeSDR
RUN git clone --depth 1 -b v23.11.0 https://github.com/myriadrf/LimeSuite.git \
    && mkdir LimeSuite/builddir
#   Airspy HF
RUN git clone --depth 1 -b 1.6.8 https://github.com/airspy/airspyhf
#   Perseus
RUN git clone --depth 1 -b fixes https://github.com/f4exb/libperseus-sdr.git
#   XTRX
RUN git clone --depth 1 https://github.com/f4exb/images.git xtrx-images \
    && cd xtrx-images \
    && git submodule init \
    && git submodule update --depth 1 \
    && cd ..
#   UHD
RUN git clone --depth 1 -b v4.9.0.1 https://github.com/EttusResearch/uhd.git
#   SDRPlay RSP1
RUN git clone https://github.com/BertoldVdb/libmirisdr-6.git \
    && cd libmirisdr-6 \
    && git -c advice.detachedHead=false checkout 1d57ab26026520326cd4adb93386b1090074bb5a \
    && cd ..
#   SoapySDR
RUN git clone --depth 1 -b soapy-sdr-0.8.1 https://github.com/pothosware/SoapySDR.git
RUN git clone https://github.com/pothosware/SoapyRemote.git \
    && cd SoapyRemote \
    && git -c advice.detachedHead=false checkout 40c3ef9053b63885b7444ce7e9ef00d2c7964c9d \
    && cd ..

# Compile...
# APTdec
FROM base_clones AS aptdec
ARG nb_cores
WORKDIR /opt/build
RUN cd aptdec \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/aptdec .. \
    && make -j${nb_cores} install

# CM256cc
FROM base_clones AS cm256cc
ARG nb_cores
WORKDIR /opt/build
RUN cd cm256cc \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/cm256cc .. \
    && make -j${nb_cores} install

# MBEVocoder (static: SDRangel links it)
FROM base_clones AS mbevocoder
ARG nb_cores
WORKDIR /opt/build
RUN cd mbevocoder \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/mbevocoder -DCMAKE_INSTALL_LIBDIR=lib \
       -DMBEVOCODER_BUILD_TOOLS=OFF -DMBEVOCODER_BUILD_TESTS=OFF .. \
    && make -j${nb_cores} install

# VocosCodec (SDRangel loads its library and models at run time from where it was found at build)
FROM base_clones AS vocoscodec
ARG nb_cores
WORKDIR /opt/build
RUN cd vocoscodec \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/vocoscodec -DCMAKE_INSTALL_LIBDIR=lib \
       -DVOCOSCODEC_BUILD_RUNTIME=ON -DVOCOSCODEC_BUILD_TESTS=OFF -DVOCOSCODEC_BUILD_TOOLS=OFF \
       -DVOCOSCODEC_RUNTIME_MODEL_DIR=/opt/install/vocoscodec/share/vocoscodec/model .. \
    && make -j${nb_cores} install

# SerialDV
FROM base_clones AS serialdv
ARG nb_cores
WORKDIR /opt/build
RUN cd serialDV \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/serialdv .. \
    && make -j${nb_cores} install

# Codec2
FROM base_clones AS codec2
ARG nb_cores
WORKDIR /opt/build
RUN cd codec2 \
    && mkdir build_linux; cd build_linux \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/codec2 .. \
    && make -j${nb_cores} install

# libsigmf
FROM base_clones AS libsigmf
ARG nb_cores
WORKDIR /opt/build
RUN cd libsigmf \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libsigmf .. \
    && make -j${nb_cores} install

# SGP4
FROM base_clones AS sgp4
ARG nb_cores
WORKDIR /opt/build
RUN cd sgp4 \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/sgp4 .. \
    && make -j${nb_cores} install

# CSPICE
FROM base_clones AS cspice
ARG nb_cores
WORKDIR /opt/build
RUN cd cspice-cmake \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/cspice -DCSPICE_BUILD_STATIC_LIBRARY=OFF .. \
    && make -j${nb_cores} install

# GGMorse
FROM base_clones AS ggmorse
ARG nb_cores
WORKDIR /opt/build
RUN cd ggmorse \
    && mkdir build; cd build \
    && cmake -Wno-dev -DGGMORSE_BUILD_TESTS=OFF -DGGMORSE_BUILD_EXAMPLES=OFF -DCMAKE_INSTALL_PREFIX=/opt/install/ggmorse .. \
    && make -j${nb_cores} install

# Inmarsat C
FROM base_clones AS inmarsatc
ARG nb_cores
WORKDIR /opt/build
RUN cd inmarsatc \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/inmarsatc .. \
    && make -j${nb_cores} install

# libacars
FROM base_clones AS libacars
ARG nb_cores
WORKDIR /opt/build
RUN cd libacars \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libacars .. \
    && make -j${nb_cores} install

# FDK AAC (static: SDRangel links it)
FROM base_clones AS fdkaac
ARG nb_cores
WORKDIR /opt/build
RUN cd fdk-aac \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/fdkaac -DCMAKE_INSTALL_LIBDIR=lib \
       -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DBUILD_PROGRAMS=OFF .. \
    && make -j${nb_cores} install

# RNNoise (autogen.sh downloads the model)
FROM base_clones AS rnnoise
ARG nb_cores
WORKDIR /opt/build
RUN cd rnnoise \
    && ./autogen.sh \
    && ./configure --prefix=/opt/install/rnnoise --disable-examples --disable-doc \
    && make -j${nb_cores} install

# libre (static: SDRangel links it; used by SDRangel from the Cellular feature on)
FROM base_clones AS libre
ARG nb_cores
WORKDIR /opt/build
RUN cd libre \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libre -DCMAKE_INSTALL_LIBDIR=lib \
       -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DLIBRE_BUILD_SHARED=OFF -DLIBRE_BUILD_STATIC=ON \
       -DUSE_BFCP=OFF -DUSE_PCP=OFF -DUSE_RTMP=OFF .. \
    && make -j${nb_cores} install

# Airspy
FROM base_clones AS airspy
ARG nb_cores
WORKDIR /opt/build
RUN cd libairspy \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libairspy .. \
    && make -j${nb_cores} install

# RTL-SDR
FROM base_clones AS rtlsdr
ARG nb_cores
WORKDIR /opt/build
RUN cd librtlsdr \
    && mkdir build; cd build \
    && cmake -Wno-dev -DDETACH_KERNEL_DRIVER=ON -DCMAKE_INSTALL_PREFIX=/opt/install/librtlsdr .. \
    && make -j${nb_cores} install

# PlutoSDR
FROM base_clones AS plutosdr
ARG nb_cores
WORKDIR /opt/build
RUN cd libiio \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libiio -DINSTALL_UDEV_RULE=OFF -DWITH_DOC=OFF -DWITH_TESTS=OFF -DHAVE_DNS_SD=OFF .. \
    && make -j${nb_cores} install

# BladeRF
FROM base_clones AS bladerf
ARG nb_cores
WORKDIR /opt/build
RUN cd bladeRF/host \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libbladeRF -DINSTALL_UDEV_RULES=OFF .. \
    && make -j${nb_cores} install
RUN mkdir /opt/install/libbladeRF/fpga \
    && wget -P /opt/install/libbladeRF/fpga https://www.nuand.com/fpga/v0.11.0/hostedxA4.rbf \
    && wget -P /opt/install/libbladeRF/fpga https://www.nuand.com/fpga/v0.11.0/hostedxA9.rbf \
    && wget -P /opt/install/libbladeRF/fpga https://www.nuand.com/fpga/v0.11.0/hostedx40.rbf \
    && wget -P /opt/install/libbladeRF/fpga https://www.nuand.com/fpga/v0.11.0/hostedx115.rbf

# HackRF
FROM base_clones AS hackrf
ARG nb_cores
WORKDIR /opt/build
RUN cd hackrf/host \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libhackrf -DINSTALL_UDEV_RULES=OFF .. \
    && make -j${nb_cores} install

# LimeSDR
FROM base_clones AS limesdr
ARG nb_cores
RUN cd /opt/build/LimeSuite/builddir \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/LimeSuite \
       -DENABLE_QUICKTEST=OFF -DENABLE_GUI=OFF -DENABLE_SOAPY_LMS7=OFF -DENABLE_EXAMPLES=OFF \
       -DENABLE_UTILITIES=OFF -DENABLE_HEADERS=ON .. \
    && make -j${nb_cores} install

# Airspy HF
FROM base_clones AS airspyhf
ARG nb_cores
WORKDIR /opt/build
RUN cd airspyhf \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libairspyhf -DINSTALL_UDEV_RULES=OFF .. \
    && make -j${nb_cores} install

# Perseus
FROM base_clones AS perseus
ARG nb_cores
WORKDIR /opt/build
RUN cd libperseus-sdr \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libperseus .. \
    && make \
    && make install

# XTRX
FROM base_clones AS xtrx
ARG nb_cores
WORKDIR /opt/build
RUN cd xtrx-images \
    && cd sources \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/xtrx-images -DENABLE_SOAPY=NO \
       -DCMAKE_DISABLE_FIND_PACKAGE_Qt5Widgets=ON -DCMAKE_DISABLE_FIND_PACKAGE_Qt5PrintSupport=ON \
       -DCMAKE_DISABLE_FIND_PACKAGE_QCustomPlot=ON .. \
    && make -j${nb_cores} install

# UHD
FROM base_clones AS uhd
ARG nb_cores
WORKDIR /opt/build
RUN cd uhd/host \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/uhd \
    -DENABLE_PYTHON_API=OFF \
    -DENABLE_EXAMPLES=OFF \
    -DENABLE_TESTS=OFF \
    -DENABLE_E320=OFF \
    -DENABLE_E300=OFF .. \
    && make -j${nb_cores} install
# Download firmware images for models requiring them at run time (see https://files.ettus.com/manual/page_images.html)
RUN /opt/install/uhd/lib/uhd/utils/uhd_images_downloader.py -t usrp1
RUN /opt/install/uhd/lib/uhd/utils/uhd_images_downloader.py -t b2xx
# RUN /opt/install/uhd/lib/uhd/utils/uhd_images_downloader.py -t e3xx_e310 - too big
# RUN /opt/install/uhd/lib/uhd/utils/uhd_images_downloader.py -t e3xx_e320_fpga - too big

# SDRPlay RSP1
FROM base_clones AS libmirisdr
ARG nb_cores
WORKDIR /opt/build
RUN cd libmirisdr-6 \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/libmirisdr -DCMAKE_INSTALL_LIBDIR=lib \
       -DSOAPY_PROBE_SERIAL=ON -DSOAPY_ROM_ON_CLOSE=ON .. \
    && make -j${nb_cores} install

# SoapySDR and its remote module
FROM base_clones AS soapysdr
ARG nb_cores
WORKDIR /opt/build
RUN cd SoapySDR \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/SoapySDR .. \
    && make -j${nb_cores} install
RUN cd SoapyRemote \
    && mkdir build; cd build \
    && cmake -Wno-dev -DCMAKE_INSTALL_PREFIX=/opt/install/SoapySDR -DCMAKE_PREFIX_PATH=/opt/install/SoapySDR .. \
    && make -j${nb_cores} install

# Create a base image plus dependencies
FROM base AS base_deps
COPY --from=aptdec --chown=sdr /opt/install /opt/install
COPY --from=cm256cc --chown=sdr /opt/install /opt/install
COPY --from=mbevocoder --chown=sdr /opt/install /opt/install
COPY --from=vocoscodec --chown=sdr /opt/install /opt/install
COPY --from=serialdv --chown=sdr /opt/install /opt/install
COPY --from=codec2 --chown=sdr /opt/install /opt/install
COPY --from=libsigmf --chown=sdr /opt/install /opt/install
COPY --from=sgp4 --chown=sdr /opt/install /opt/install
COPY --from=cspice --chown=sdr /opt/install /opt/install
COPY --from=ggmorse --chown=sdr /opt/install /opt/install
COPY --from=inmarsatc --chown=sdr /opt/install /opt/install
COPY --from=libacars --chown=sdr /opt/install /opt/install
COPY --from=fdkaac --chown=sdr /opt/install /opt/install
COPY --from=rnnoise --chown=sdr /opt/install /opt/install
COPY --from=libre --chown=sdr /opt/install /opt/install
COPY --from=airspy --chown=sdr /opt/install /opt/install
COPY --from=rtlsdr --chown=sdr /opt/install /opt/install
COPY --from=plutosdr --chown=sdr /opt/install /opt/install
COPY --from=bladerf --chown=sdr /opt/install /opt/install
COPY --from=hackrf --chown=sdr /opt/install /opt/install
COPY --from=limesdr --chown=sdr /opt/install /opt/install
COPY --from=airspyhf --chown=sdr /opt/install /opt/install
COPY --from=perseus --chown=sdr /opt/install /opt/install
COPY --from=xtrx --chown=sdr /opt/install /opt/install
COPY --from=libmirisdr --chown=sdr /opt/install /opt/install
COPY --from=uhd --chown=sdr /opt/install /opt/install
COPY --from=soapysdr --chown=sdr /opt/install /opt/install
# This is to allow sharing pulseaudio with the host
COPY --chmod=644 pulse-client.conf /etc/pulse/client.conf

# SDRangel is fetched in its own stage, apart from the libraries: a new SDRangel
# version does not rebuild them, and the clone label (default: the build time)
# fetches it again even when the tag is the same
FROM base AS sdrangel_clone
ARG sdrangel_tag
ARG clone_label
WORKDIR /opt/build
RUN git init -b master sdrangel \
    && cd sdrangel \
    && git remote add origin https://github.com/f4exb/sdrangel.git \
    && git fetch --depth 1 origin ${sdrangel_tag} \
    && git -c advice.detachedHead=false checkout FETCH_HEAD \
    && mkdir build \
    && echo "${clone_label}" > build/clone_label.txt

# Create a base image for all GUIs
FROM base_deps AS gui
ARG nb_cores
COPY --from=sdrangel_clone --chown=sdr /opt/build/sdrangel /opt/build/sdrangel
WORKDIR /opt/build/sdrangel/build
RUN cmake -Wno-dev -DDEBUG_OUTPUT=ON -DRX_SAMPLE_24BIT=ON -DBUILD_SERVER=OFF \
    -DMIRISDR_DIR=/opt/install/libmirisdr \
    -DAIRSPY_DIR=/opt/install/libairspy \
    -DAIRSPYHF_DIR=/opt/install/libairspyhf \
    -DBLADERF_DIR=/opt/install/libbladeRF \
    -DHACKRF_DIR=/opt/install/libhackrf \
    -DRTLSDR_DIR=/opt/install/librtlsdr \
    -DLIMESUITE_DIR=/opt/install/LimeSuite \
    -DIIO_DIR=/opt/install/libiio \
    -DAPT_DIR=/opt/install/aptdec \
    -DCM256CC_DIR=/opt/install/cm256cc \
    -DMBEVOCODER_DIR=/opt/install/mbevocoder \
    -DVOCOSCODEC_DIR=/opt/install/vocoscodec \
    -DSERIALDV_DIR=/opt/install/serialdv \
    -DCODEC2_DIR=/opt/install/codec2 \
    -DLIBSIGMF_DIR=/opt/install/libsigmf \
    -DSGP4_DIR=/opt/install/sgp4 \
    -DCSPICE_DIR=/opt/install/cspice \
    -DGGMORSE_DIR=/opt/install/ggmorse \
    -DINMARSATC_DIR=/opt/install/inmarsatc \
    -DLIBACARS_DIR=/opt/install/libacars \
    -DFDKAAC_DIR=/opt/install/fdkaac \
    -DRNNOISE_DIR=/opt/install/rnnoise \
    -DLIBRE_DIR=/opt/install/libre \
    -DPERSEUS_DIR=/opt/install/libperseus \
    -DXTRX_DIR=/opt/install/xtrx-images \
    -DUHD_DIR=/opt/install/uhd \
    -DSOAPYSDR_DIR=/opt/install/SoapySDR \
    -DCMAKE_INSTALL_PREFIX=/opt/install/sdrangel .. \
    && make -j${nb_cores} install
COPY --from=bladerf --chown=sdr /opt/install/libbladeRF/fpga /opt/install/sdrangel
# Configure SSH for X-forwarding to be able to start the UI from ssh connection
RUN sudo sed -i '/X11Forwarding/c\X11Forwarding yes' /etc/ssh/sshd_config \
    && sudo sed -i '/X11UseLocalhost/c\X11UseLocalhost no' /etc/ssh/sshd_config

# The final "vanilla" GUI version with no particular hardware dependencies
FROM gui AS vanilla
# Start SDRangel and some more services on which SDRangel depends
COPY --chmod=755 start_gui.sh /start.sh
COPY --chmod=755 restart_gui.sh /home/sdr/restart.sh
WORKDIR /home/sdr
ENTRYPOINT ["/start.sh"]

# The final "linux_nvidia" GUI version for running with NVidia GPU
FROM gui AS linux_nvidia
RUN sudo apt-get update && sudo apt-get install -y mesa-utils binutils kmod
# install nvidia driver
ADD NVIDIA-DRIVER.run /tmp/NVIDIA-DRIVER.run
RUN sudo sh /tmp/NVIDIA-DRIVER.run -s --ui=none --no-kernel-module --install-libglvnd --no-questions
RUN sudo rm /tmp/NVIDIA-DRIVER.run
# Start SDRangel and some more services on which SDRangel depends
COPY --chmod=755 start_gui.sh /start.sh
COPY --chmod=755 restart_gui.sh /home/sdr/restart.sh
WORKDIR /home/sdr
ENTRYPOINT ["/start.sh"]

# The final server version
FROM base_deps AS server
ARG rx_24bits
ARG nb_cores
COPY --from=sdrangel_clone --chown=sdr /opt/build/sdrangel /opt/build/sdrangel
WORKDIR /opt/build/sdrangel/build
RUN cmake -Wno-dev -DDEBUG_OUTPUT=ON -DRX_SAMPLE_24BIT=${rx_24bits} -DBUILD_GUI=OFF \
    -DMIRISDR_DIR=/opt/install/libmirisdr \
    -DAIRSPY_DIR=/opt/install/libairspy \
    -DAIRSPYHF_DIR=/opt/install/libairspyhf \
    -DBLADERF_DIR=/opt/install/libbladeRF \
    -DHACKRF_DIR=/opt/install/libhackrf \
    -DRTLSDR_DIR=/opt/install/librtlsdr \
    -DLIMESUITE_DIR=/opt/install/LimeSuite \
    -DIIO_DIR=/opt/install/libiio \
    -DAPT_DIR=/opt/install/aptdec \
    -DCM256CC_DIR=/opt/install/cm256cc \
    -DMBEVOCODER_DIR=/opt/install/mbevocoder \
    -DVOCOSCODEC_DIR=/opt/install/vocoscodec \
    -DSERIALDV_DIR=/opt/install/serialdv \
    -DCODEC2_DIR=/opt/install/codec2 \
    -DLIBSIGMF_DIR=/opt/install/libsigmf \
    -DSGP4_DIR=/opt/install/sgp4 \
    -DCSPICE_DIR=/opt/install/cspice \
    -DGGMORSE_DIR=/opt/install/ggmorse \
    -DINMARSATC_DIR=/opt/install/inmarsatc \
    -DLIBACARS_DIR=/opt/install/libacars \
    -DFDKAAC_DIR=/opt/install/fdkaac \
    -DRNNOISE_DIR=/opt/install/rnnoise \
    -DLIBRE_DIR=/opt/install/libre \
    -DPERSEUS_DIR=/opt/install/libperseus \
    -DXTRX_DIR=/opt/install/xtrx-images \
    -DUHD_DIR=/opt/install/uhd \
    -DSOAPYSDR_DIR=/opt/install/SoapySDR \
    -DCMAKE_INSTALL_PREFIX=/opt/install/sdrangel .. \
    && make -j${nb_cores} install
COPY --from=bladerf --chown=sdr /opt/install/libbladeRF/fpga /opt/install/sdrangel
# Start SDRangel and some more services on which SDRangel depends
COPY --chmod=755 start_server.sh /start.sh
COPY --chmod=755 restart_server.sh /home/sdr/restart.sh
WORKDIR /home/sdr
ENTRYPOINT ["/start.sh"]
