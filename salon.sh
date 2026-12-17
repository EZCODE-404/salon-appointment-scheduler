#! /bin/bash
set -e

# Read SQL from stdin and print just the result.
run_sql() {
  psql -X -qAt -U freecodecamp -d salon -v ON_ERROR_STOP=1 "$@"
}

printf '\n~~~~~ MY SALON ~~~~~\n\nWelcome to My Salon, how can I help you?\n\n'

menu=$(run_sql <<< "SELECT service_id || ') ' || name FROM services ORDER BY service_id;")

while true; do
  echo "$menu"
  IFS= read SERVICE_ID_SELECTED || exit 0

  service=$(run_sql -v id="$SERVICE_ID_SELECTED" <<'SQL'
SELECT name FROM services WHERE service_id::text = :'id';
SQL
  )

  if [[ -n $service ]]; then
    break
  fi

  printf '\nI could not find that service. What would you like today?\n'
done

printf "\nWhat's your phone number?\n"
IFS= read CUSTOMER_PHONE || exit 0

CUSTOMER_NAME=$(run_sql -v phone="$CUSTOMER_PHONE" <<'SQL'
SELECT name FROM customers WHERE phone = :'phone';
SQL
)

if [[ -z $CUSTOMER_NAME ]]; then
  printf "\nI don't have a record for that phone number, what's your name?\n"
  IFS= read CUSTOMER_NAME || exit 0

  # Keep the existing name if the phone number was registered in the meantime.
  CUSTOMER_NAME=$(run_sql -v phone="$CUSTOMER_PHONE" -v name="$CUSTOMER_NAME" <<'SQL'
INSERT INTO customers (phone, name)
VALUES (:'phone', :'name')
ON CONFLICT (phone) DO NOTHING;

SELECT name FROM customers WHERE phone = :'phone';
SQL
  )
fi

printf '\nWhat time would you like your %s, %s?\n' "$service" "$CUSTOMER_NAME"
IFS= read SERVICE_TIME || exit 0

run_sql -v phone="$CUSTOMER_PHONE" -v id="$SERVICE_ID_SELECTED" -v time="$SERVICE_TIME" <<'SQL'
INSERT INTO appointments (customer_id, service_id, time)
SELECT customer_id, :'id'::int, :'time'
FROM customers
WHERE phone = :'phone';
SQL

printf '\nI have put you down for a %s at %s, %s.\n' "$service" "$SERVICE_TIME" "$CUSTOMER_NAME"
