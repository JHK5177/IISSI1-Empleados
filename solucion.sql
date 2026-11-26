USE employees_db;

-- EJERCICIO 1 ###################################################################

DELIMITER //

CREATE OR REPLACE PROCEDURE p_end_contract(
	IN p_employee_id INT,
	IN p_end_date DATE
)
BEGIN
	DECLARE v_exists INT DEFAULT 0;
	DECLARE v_end_date DATE;
	DECLARE v_boss_id INT;
	
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	BEGIN
		ROLLBACK;
		RESIGNAL;
	END;
	
	START TRANSACTION;
	
	SELECT COUNT(*), MAX(e.end_date), MAX(e.boss_id)
	INTO v_exists, v_end_date, v_boss_id
	FROM employees e
	WHERE e.employee_id = p_employee_id;
	
	IF v_exists = 0 THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'El empleado no existe';
	END IF;
	
	IF v_end_date IS NOT NULL THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'El contrato del empleado ya ha finalizado';
	END IF;
	
	UPDATE employees
	SET end_date = p_end_date
	WHERE employee_id = p_employee_id;
	
	UPDATE employees
	SET boss_id = v_boss_id
	WHERE boss_id = p_employee_id AND end_date IS NULL;
	
	COMMIT;
END //


CREATE OR REPLACE FUNCTION f_num_subordinates(p_employee_id INT) RETURNS INT
BEGIN
	DECLARE v_count INT DEFAULT 0;
	
	SELECT COUNT(*)
	INTO v_count
	FROM employees e
	WHERE e.boss_id = p_employee_id AND e.end_date IS NULL;
	
	RETURN v_count;
END //

DELIMITER ;

-- PRUEBA #######################################################################

CALL p_populate();

-- Pedro (1) tiene tres subordinados (Luis, Ana y Daniel), pero solo Daniel está activo

SELECT f_num_subordinates(1);		-- 1
CALL p_end_contract(1, '2026-12-31');

-- Pedro tiene fecha de fin y Daniel pasa a su jefe (Pedro no tiene: queda sin jefe)

SELECT * FROM employees;
SELECT f_num_subordinates(1);		-- 0

-- Deben fallar
CALL p_end_contract(4, '2026-12-31');	-- Luis ya terminó
CALL p_end_contract(4, '2026-12-31');	-- no existe



-- EJERCICIO 2 ###################################################################

DELIMITER //

CREATE OR REPLACE PROCEDURE p_raise_department_salaries(
	IN p_department_id INT,
	IN p_percentage DOUBLE
)
BEGIN
	DECLARE v_active_count INT DEFAULT 0;
	
	IF p_percentage IS NULL OR p_percentage <= 0 OR p_percentage > 10 THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'El porcentaje de subida debe ser mayor que 0 y como mucho 10';
	END IF;
	
	SELECT COUNT(*)
	INTO v_active_count
	FROM employees e
	WHERE e.department_id = p_department_id AND e.end_date IS NULL;
	
	IF v_active_count = 0 THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'El departamento no tiene empleados activos';
	END IF;
	
	UPDATE employees
	SET salary = salary * (1 + (p_percentage / 100.0))
	WHERE department_id = p_department_id AND end_date IS NULL;
END //

CREATE OR REPLACE FUNCTION f_seniority(p_employee_id INT) RETURNS INT
BEGIN
	DECLARE v_start_date DATE;
	
	SELECT e.start_date
	INTO v_start_date
	FROM employees e
	WHERE e.employee_id = p_employee_id;
	
	IF v_start_date IS NULL THEN
		RETURN NULL;
	END IF;
	
	RETURN TIMESTAMPDIFF(YEAR, v_start_date, CURDATE());
END //

DELIMITER ;

-- Consulta ordenando a los empleados por antigüedad

SELECT e.*, f_seniority(e.employee_id) AS seniority
FROM employees e
ORDER BY f_seniority(e.employee_id) DESC, e.employee_id ASC;


















-- PRUEBA #######################################################################

CALL p_populate();

-- En Arte (1) suben Pedro (2300 -> 2415), Jose (2500 -> 2625) y Daniel (1500 -> 1575);
-- Luis y Ana ya terminaron y no cambian

CALL p_raise_department_salaries(1, 5);
SELECT * FROM employees;

-- Deben fallar

CALL p_raise_department_salaries(1, 15);	-- más del 10%
CALL p_raise_department_salaries(3, 5);	-- Informática no tiene empleados activos

-- Antigüedad de Pedro (depende del día en que se ejecute)

SELECT f_seniority(1);












