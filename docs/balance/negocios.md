# Economía de los negocios (HU-80)

Revisión del 16 dic 2026. Los valores están en `config/balance.json`, sección `businesses`. Son propuestos por Claude y siguen sin confirmar.

## Cuánto vende un negocio

Ingreso por minuto = ingreso base × nivel × hitos × precio × empleados × **demanda**.

La demanda multiplica cuatro partes:

| Parte | Valores |
| --- | --- |
| Barrio | ×1,2 si es tuyo, ×0,8 si es de un rival, ×1 si no tiene dueño |
| Competencia | −15 % por cada negocio rival en el mismo barrio. Con precio bajo cuenta la mitad y con precio alto el doble. Nunca baja de ×0,5 |
| Hora | ×1,35 en sus horas pico y ×0,85 fuera de ellas. Fruta y tortillas pican de 6 a 12, flores de 12 a 16, restaurante y TV de 18 a 23. Los demás venden igual todo el día |
| Noticias | ×0,6 si hay una marcha u operativo en su barrio |

Offline (con gerente) se usa el promedio del día en lugar de la hora.

## Costos

- Insumos: 20 % del ingreso.
- Empleados: su salario por hora.
- Gerente: su salario por hora.
- Arriendo: 0,5 % del precio del negocio por hora de juego.

Un negocio puede dar pérdida si se maneja mal. Por ejemplo: todos los empleados, precio bajo, barrio rival, fuera de su hora y con una marcha.

## Cuánto tarda en pagarse

Supuestos: nivel 1, precio normal, sin empleados y demanda normal. La meta es de 3 a 24 horas de juego activo (`payback_hours`), y la prueba `test_every_shop_pays_back_in_a_reasonable_time` la vigila. Los negocios de ciudad tardan más porque además dan efectos a la empresa.

| Negocio | Precio | Ingreso/h | Arriendo/h | Ganancia/h | Se paga en | Horas pico |
| --- | --- | --- | --- | --- | --- | --- |
| fruit | $3,000 | $900 | $15 | $705 | 4.3 h | morning |
| flowers | $6,000 | $1,500 | $30 | $1,170 | 5.1 h | midday |
| tortillas | $12,000 | $2,700 | $60 | $2,100 | 5.7 h | morning |
| mechanic | $25,000 | $3,600 | $125 | $2,755 | 9.1 h | todo el día |
| gas | $40,000 | $4,800 | $200 | $3,640 | 11.0 h | todo el día |
| restaurant | $60,000 | $9,000 | $300 | $6,900 | 8.7 h | evening |
| radio | $80,000 | $7,200 | $400 | $5,360 | 14.9 h | todo el día |
| newsroom | $120,000 | $9,000 | $600 | $6,600 | 18.2 h | todo el día |
| logistics | $150,000 | $12,000 | $750 | $8,850 | 16.9 h | todo el día |
| tv | $200,000 | $15,000 | $1,000 | $11,000 | 18.2 h | evening |
| tech | $300,000 | $36,000 | $1,500 | $27,300 | 11.0 h | todo el día |

La simulación de 30 días (`tools/simulate_balance.gd`) sigue cumpliendo sus metas con estos cambios.
