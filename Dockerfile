# The v3.1 image supplies Perl/Catalyst and native libraries. Application code
# comes ONLY from this checkout, not from the image or an online installer.
FROM --platform=linux/amd64 fixmystreet/fixmystreet:v3.1@sha256:359fc13f0bad7d62e6ab33b291f87f2bb1f815a3f3caf5fac462559ab8e113b6 AS application

USER root
WORKDIR /var/www/fixmystreet/fixmystreet
RUN find . -mindepth 1 -maxdepth 1 ! -name local -exec rm -rf {} +
COPY --chown=fms:fms . .
# Missing submodules must fail instead of silently using image code.
RUN test -f commonlib/perllib/mySociety/Config.pm \
    && chmod +x bin/* script/* commonlib/bin/* \
    && cp conf/general.yml-docker conf/general.yml
USER fms
# Baiki has checked-in CSS from the old Compass toolchain. Keep those assets;
# its base.scss cannot be compiled by the core's libsass compiler.
RUN bin/make_css default fixmystreet \
    && commonlib/bin/gettext-makemo
USER root
ENV FMS_ROOT=/var/www/fixmystreet/fixmystreet
EXPOSE 9000
ENTRYPOINT ["/bin/bash", "/var/www/fixmystreet/fixmystreet/docker/entrypoint.sh"]

# Serve the same source and compiled assets as the application, without host
# bind mounts or a persistent static-assets volume hiding new image files.
FROM --platform=linux/amd64 nginx:1.15.3@sha256:c0b69559d28fb325a64c6c8f47d14c26b95aa047312b29c699da10380e90b4d7 AS web
COPY conf/nginx.conf-docker /etc/nginx/conf.d/default.conf
COPY --from=application /var/www/fixmystreet/fixmystreet/web /var/www/fixmystreet/fixmystreet/web
