FROM andruche/greenplum:6

USER root

# Настраиваем SSH для localhost без пароля
RUN ssh-keygen -t rsa -f /root/.ssh/id_rsa -N "" -q && \
    cat /root/.ssh/id_rsa.pub >> /root/.ssh/authorized_keys && \
    chmod 600 /root/.ssh/authorized_keys && \
    chmod 700 /root/.ssh && \
    mkdir -p /home/gpadmin/.ssh && \
    cp /root/.ssh/id_rsa /home/gpadmin/.ssh/id_rsa && \
    cp /root/.ssh/id_rsa.pub /home/gpadmin/.ssh/id_rsa.pub && \
    cp /root/.ssh/authorized_keys /home/gpadmin/.ssh/authorized_keys && \
    chown -R gpadmin:gpadmin /home/gpadmin/.ssh && \
    chmod 600 /home/gpadmin/.ssh/authorized_keys && \
    chmod 600 /home/gpadmin/.ssh/id_rsa && \
    chmod 644 /home/gpadmin/.ssh/id_rsa.pub && \
    echo "StrictHostKeyChecking no" >> /etc/ssh/ssh_config && \
    echo "UserKnownHostsFile /dev/null" >> /etc/ssh/ssh_config

# Удаляем базовый entrypoint (он запускает старый кластер с 2 сегментами)
RUN rm -f /entrypoint.sh

# Конфигурация gpinitsystem для 10 сегментов
COPY gpinitsystem_config /data/gpinitsystem_config

# Инициализационный скрипт
COPY gpdb_init.sh /gpdb_init.sh
RUN chmod +x /gpdb_init.sh && chown gpadmin:gpadmin /gpdb_init.sh

ENTRYPOINT ["/gpdb_init.sh"]
CMD []
