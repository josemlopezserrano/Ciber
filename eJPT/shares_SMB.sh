#!/bin/bash

# Comprobar que se han pasado los argumentos correctos
if [ "$#" -ne 2 ]; then
    echo "Uso: $0 <archivo_de_shares.txt> <direccion_IP_o_host>"
    exit 1
fi

ARCHIVO="$1"
OBJETIVO="$2"

# Comprobar si el archivo existe
if [ ! -f "$ARCHIVO" ]; then
    echo "Error: No se puede leer el archivo '$ARCHIVO'."
    exit 1
fi

echo "Iniciando comprobación anónima de shares en $OBJETIVO..."
echo "--------------------------------------------------------"

# Leer el archivo línea a línea
while IFS= read -r share || [ -n "$share" ]; do
    # Limpiar posibles retornos de carro (útil si el txt viene de Windows)
    share=$(echo "$share" | tr -d '\r')
    
    # Ignorar líneas vacías
    if [ -z "$share" ]; then
        continue
    fi

    # -N: Conexión anónima (sin pedir contraseña)
    # -c "quit": Se conecta y sale inmediatamente
    # Redirigimos stderr a stdout para poder capturar los mensajes de error
    salida=$(smbclient //"$OBJETIVO"/"$share" -N -c "quit" 2>&1)

    # Si la salida contiene BAD_NETWORK_NAME, el share no existe.
    # Si contiene CONNECTION_REFUSED, el puerto SMB está cerrado.
    if echo "$salida" | grep -q "NT_STATUS_CONNECTION_REFUSED\|NT_STATUS_HOST_UNREACHABLE"; then
        echo "[-] Error de red: No se puede alcanzar el servidor o el puerto SMB está cerrado."
        break
    elif ! echo "$salida" | grep -q "NT_STATUS_BAD_NETWORK_NAME"; then
        # Si no nos da el error de "nombre de red malo", significa que existe.
        # Ojo: podría devolver NT_STATUS_ACCESS_DENIED, lo cual significa que 
        # existe pero no tienes permisos anónimos para entrar, pero el share *existe*.
        echo "[+] Encontrado: $share"
    fi

done < "$ARCHIVO"

echo "--------------------------------------------------------"
echo "Comprobación finalizada."
