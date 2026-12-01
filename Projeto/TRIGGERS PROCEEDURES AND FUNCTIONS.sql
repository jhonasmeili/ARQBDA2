-- =================
--    PROCEDURES
-- =================

--BLOCO VERIFICADOR
--Procedimento mais importante to sistema, garantindo que o número do candidato seja compatível com o seu cargo e o seu partido
--Requer um número de candidato, um número de partido, e um id de cargo
CREATE OR REPLACE PROCEDURE BLOCO_VERIFICADOR (p_numero_candidato CANDIDATO.NUMERO_CANDIDATO%TYPE, p_numero_partido PARTIDO.NUMERO_PARTIDO%TYPE, p_cargo CARGO.ID_CARGO%TYPE)
IS
    p_alcance INT;
    P_alcance_max INT;   
BEGIN
    IF p_cargo = 7 OR p_cargo = 8 THEN
        p_alcance := p_numero_partido * 1000;
        p_alcance_max := p_alcance + 999;
    ELSIF p_cargo = 6 THEN
        p_alcance := p_numero_partido * 100;
        p_alcance_max := p_alcance + 99;
    ELSIF p_cargo = 5 THEN
        p_alcance := p_numero_partido * 10;
        p_alcance_max := p_alcance + 9;
    END IF;
    
    IF p_cargo = 1 OR p_cargo = 3 THEN
        IF p_numero_partido != p_numero_candidato THEN
            RAISE_APPLICATION_ERROR(-20004, 'PRESIDENTES E GOVERNADORES DEVEM TER O MESMO NÚMERO DO PARTIDO');
        END IF;
    ELSIF p_cargo = 2 OR p_cargo = 4 THEN
        IF p_numero_candidato > 99 OR p_numero_candidato < 10 THEN
            RAISE_APPLICATION_ERROR(-20011, 'VICE-GOVERNADORES E VICE-PRESIDENTES DEVEM TER NUMERO ENTRE 10 E 99');
        END IF;
    ELSIF p_cargo = 5 THEN
        IF p_numero_candidato > p_alcance_max OR p_numero_candidato < p_alcance THEN
            RAISE_APPLICATION_ERROR(-20005, 'SENADORES DO PARTIDO ' || p_numero_partido || ' DEVEM TER NÚMERO ENTRE ' || p_alcance || ' E ' || p_alcance_max);
        END IF;
    ELSIF p_cargo = 9 OR p_cargo = 10 THEN
        IF p_numero_candidato > 999 OR p_numero_candidato < 100 THEN
            RAISE_APPLICATION_ERROR(-20011, 'SUPLENTES DEVEM TER NUMERO ENTRE 100 E 999');
        END IF;
    ELSIF p_cargo = 7 OR p_cargo = 8 THEN
        IF p_numero_candidato > p_alcance_max OR p_numero_candidato < p_alcance THEN
            RAISE_APPLICATION_ERROR(-20006, 'DEPUTADOS ESTAUAIS E DISTRITAIS DO PARTIDO ' || p_numero_partido || ' DEVEM TER NÚMERO ENTRE ' || p_alcance || ' E ' || p_alcance_max);
        END IF;
    ELSIF p_cargo = 6 THEN
        IF p_numero_candidato > p_alcance_max OR p_numero_candidato < p_alcance THEN
            RAISE_APPLICATION_ERROR(-20007, 'DEPUTADOS FEDERAIS DO PARTIDO ' || p_numero_partido || ' DEVEM TER NÚMERO ENTRE ' || p_alcance || ' E ' || p_alcance_max );
        END IF;
    END IF;
END;
/

--Procedimento para mudar o partido de um candidato
--Este tipo de mudança requer a mudança do numero do candidato
--Pode ser utilizado também para mudar o número do candidato sem mudar o partido
--Requer o CPF de um candidato, o número de seu novo partido, e o novo número de candidato
--Não pode ser executado após a inserção dos votos
CREATE OR REPLACE PROCEDURE MUDAR_PARTIDO_CANDIDATO (cpf_candidato_mudar CANDIDATO.CPF_CANDIDATO%TYPE, nr_partido_novo PARTIDO.NUMERO_PARTIDO%TYPE, nr_candidato_novo CANDIDATO.NUMERO_CANDIDATO%TYPE)
IS
    p_abrangencia UF.ID_UF%TYPE;
    p_cargo CARGO.ID_CARGO%TYPE;
BEGIN
    SELECT ID_ABRANGENCIA, ID_CARGO INTO p_abrangencia, p_cargo FROM CANDIDATO WHERE CPF_CANDIDATO = cpf_candidato_mudar;
    BLOCO_VERIFICADOR(nr_candidato_novo, nr_partido_novo, p_cargo);
    UPDATE CANDIDATO SET NUMERO_CANDIDATO = nr_candidato_novo, NUMERO_PARTIDO = nr_partido_novo WHERE CPF_CANDIDATO = cpf_candidato_mudar AND ID_ABRANGENCIA = p_abrangencia AND ID_CARGO = p_cargo;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20008, 'CANDIDATO NÃO ENCONTRADO');
END;
/

--Procedimento para mudar o cargo de pleito de um candidato
--Este tipo de mudança requer a mudança do numero do candidato
--Pode ser utilizado também para mudar o número do candidato sem mudar o cargo
--Automaticamente muda a abrangência para nacional (0, 'BR') se o novo cargo for de presidente ou vice-presidente
--Requer o CPF de um candidato, o número de seu novo cargo, e o novo número de candidato
--Não pode ser executado após a inserção dos votos
CREATE OR REPLACE PROCEDURE MUDAR_CARGO_CANDIDATO (cpf_candidato_mudar CANDIDATO.CPF_CANDIDATO%TYPE, nr_cargo_novo CARGO.ID_CARGO%TYPE, nr_candidato_novo CANDIDATO.NUMERO_CANDIDATO%TYPE)
IS
    p_abrangencia UF.ID_UF%TYPE;
    p_partido PARTIDO.NUMERO_PARTIDO%TYPE;
BEGIN
    SELECT ID_ABRANGENCIA, NUMERO_PARTIDO INTO p_abrangencia, p_partido FROM CANDIDATO WHERE CPF_CANDIDATO = cpf_candidato_mudar;
    BLOCO_VERIFICADOR(nr_candidato_novo, p_partido, nr_cargo_novo);
    IF nr_cargo_novo = 1 OR nr_cargo_novo = 2 THEN
        UPDATE CANDIDATO SET NUMERO_CANDIDATO = nr_candidato_novo, ID_CARGO = nr_cargo_novo, ID_ABRANGENCIA = 0, SIGLA_ABRANGENCIA = 'BR' WHERE CPF_CANDIDATO = cpf_candidato_mudar;
    ELSE
        UPDATE CANDIDATO SET NUMERO_CANDIDATO = nr_candidato_novo, ID_CARGO = nr_cargo_novo WHERE CPF_CANDIDATO = cpf_candidato_mudar AND ID_ABRANGENCIA = p_abrangencia;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20008, 'CANDIDATO NÃO ENCONTRADO');
END;
/

--Procedimento para mudar a abrangencia de um candidato
--Este tipo de mudança requer a mudança do numero do candidato
--Pode ser utilizado também para mudar o número do candidato sem mudar a abrangencia
--Requer o CPF de um candidato, o número de sua nova abrangencia, e o novo número de candidato
--Não pode ser executado após a inserção dos votos
CREATE OR REPLACE PROCEDURE MUDAR_ABRANGENCIA_CANDIDATO (cpf_candidato_mudar CANDIDATO.CPF_CANDIDATO%TYPE, nr_abrangencia_nova UF.ID_UF%TYPE, nr_candidato_novo CANDIDATO.NUMERO_CANDIDATO%TYPE)
IS
    p_cargo CARGO.ID_CARGO%TYPE;
    p_partido PARTIDO.NUMERO_PARTIDO%TYPE;
    p_sigla UF.SIGLA_UF%TYPE;
BEGIN
    SELECT ID_CARGO, NUMERO_PARTIDO INTO p_cargo, p_partido FROM CANDIDATO WHERE CPF_CANDIDATO = cpf_candidato_mudar;
    SELECT SIGLA_UF INTO p_sigla FROM UF WHERE ID_UF = nr_abrangencia_nova;
    BLOCO_VERIFICADOR(nr_candidato_novo, p_partido, p_cargo);
    UPDATE CANDIDATO SET NUMERO_CANDIDATO = nr_candidato_novo, ID_ABRANGENCIA = nr_abrangencia_nova, SIGLA_ABRANGENCIA = p_sigla WHERE CPF_CANDIDATO = cpf_candidato_mudar AND ID_CARGO = p_cargo;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20010, 'CANDIDATO OU ABRANGÊNCIA NÃO ENCONTRADO');
END;
/

--Procedimento para gerar legendas partidarias para os cargos de deputado estadual, distrital, e federal
--Atualmente não está implementado, mas ainda sim já está em funcionamento
CREATE OR REPLACE PROCEDURE GERAR_LEGENDAS_PARTIDARIAS
IS
    p_sigla_partido PARTIDO.SIGLA_PARTIDO%TYPE;
    p_sigla_abrangencia UF.SIGLA_UF%TYPE;
    p_verificador INT;
BEGIN
    FOR i IN 10..100 LOOP
        SELECT COUNT(*) INTO p_verificador FROM PARTIDO WHERE NUMERO_PARTIDO = i;
        IF p_verificador = 1 THEN
            SELECT SIGLA_PARTIDO INTO p_sigla_partido FROM PARTIDO WHERE NUMERO_PARTIDO = i;
            FOR j IN 10..100 LOOP
                SELECT COUNT(*) INTO p_verificador FROM UF WHERE ID_UF = j;
                IF p_verificador = 1 THEN
                    SELECT SIGLA_UF INTO p_sigla_abrangencia FROM UF WHERE ID_UF = j;
                    INSERT INTO CANDIDATO (CPF_CANDIDATO,NUMERO_CANDIDATO,ID_CARGO,ID_ABRANGENCIA,SIGLA_ABRANGENCIA,NUMERO_PARTIDO,NOME_CANDIDATO) VALUES (i || j, i, 60, j, p_sigla_abrangencia, i, 'Legenda ' || p_sigla_partido || '-' || p_sigla_abrangencia);
                    INSERT INTO CANDIDATO (CPF_CANDIDATO,NUMERO_CANDIDATO,ID_CARGO,ID_ABRANGENCIA,SIGLA_ABRANGENCIA,NUMERO_PARTIDO,NOME_CANDIDATO) VALUES (i || j || 0, i, 70, j, p_sigla_abrangencia, i, 'Legenda ' || p_sigla_partido || '-' || p_sigla_abrangencia);
                    UPDATE CANDIDATO SET ID_CARGO = 80 WHERE NUMERO_CANDIDATO = i AND ID_CARGO = 70 AND ID_ABRANGENCIA = 53;
                END IF;
            END LOOP;
        END IF;
    END LOOP;
END;
/


-- =================
--     TRIGGERS
-- =================

--Impede que seja criada uma unidade federativa dentro da região 0 (Brasil)
--A única excessão é a UF de id 0 Brasil, ambas existentes por questão de abrangência eleitoral
CREATE OR REPLACE TRIGGER INSERT_OR_UPDATE_UF_SAFEGUARD
BEFORE INSERT OR UPDATE ON UF
FOR EACH ROW
BEGIN
    IF :NEW.ID_REGIAO = 0 THEN
        IF :NEW.ID_UF !=  0 THEN
            RAISE_APPLICATION_ERROR(-20001, 'NOVA UF NÃO PODE TER O BRASIL COMO ABRANGÊNCIA');
        END IF;
    END IF;
END;
/

--Impede que sejam criados municipios dentro da uf 0 (Brasil)
CREATE OR REPLACE TRIGGER INSERT_OR_UPDATE_MUNICIPIO_SAFEGUARD
BEFORE INSERT OR UPDATE ON MUNICIPIO
FOR EACH ROW
BEGIN
    IF :NEW.ID_UF = 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'NOV0 MUNICIPIO NÃO PODE TER O BRASIL COMO ABRANGÊNCIA');
    END IF;
END;
/

--Gatilho que serve para conciliar o id da abrangencia de um candidato (ID_UF/ID_ABRANGENCIA) com a sigla (SIGLA_UF/SIGLA_ABRANGENCIA)
--Também serve para recuperar um dado a partir do outro
--Existe por questão de formatação de dados, já que os dados dos candidatos não possuiam ID, apenas siglas
CREATE OR REPLACE TRIGGER INSERT_OR_UPDATE_CANDIDATO_FORMATTING
BEFORE INSERT OR UPDATE ON CANDIDATO
FOR EACH ROW
DECLARE
    form_uf_id UF.ID_UF%TYPE;
    form_sigla_uf UF.SIGLA_UF%TYPE;
BEGIN
    IF :NEW.ID_ABRANGENCIA IS NULL THEN
        SELECT ID_UF INTO form_uf_id FROM UF WHERE SIGLA_UF = :NEW.SIGLA_ABRANGENCIA;
        :NEW.ID_ABRANGENCIA := form_uf_id;
    ELSIF :NEW.SIGLA_ABRANGENCIA IS NULL THEN
        SELECT SIGLA_UF INTO form_sigla_uf FROM UF WHERE ID_UF = :NEW.ID_ABRANGENCIA;
        :NEW.SIGLA_ABRANGENCIA := form_sigla_uf;
    ELSE
        SELECT ID_UF INTO form_uf_id FROM UF WHERE SIGLA_UF = :NEW.SIGLA_ABRANGENCIA;
        IF form_uf_id != :NEW.ID_ABRANGENCIA THEN
            RAISE_APPLICATION_ERROR(-20009, 'ID E SIGLA NÃO BATEM');
        END IF;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20003, 'UF NÃO ENCONTRADA');
END;
/

CREATE OR REPLACE TRIGGER INSERT_OR_UPDATE_CANDIDATO_SAFEGUARD
BEFORE INSERT OR UPDATE ON CANDIDATO
FOR EACH ROW
BEGIN
    BLOCO_VERIFICADOR(:NEW.NUMERO_CANDIDATO, :NEW.NUMERO_PARTIDO, :NEW.ID_CARGO);
END;
/

--Gatilho que serve para conciliar o id da abrangencia de uma entrada de voto (ID_UF/ID_ABRANGENCIA) com a sigla (SIGLA_UF/SIGLA_ABRANGENCIA)
--Também serve para recuperar um dado a partir do outro
--Existe por questão de formatação de dados, já que os dados dos votos não possuiam ID, apenas siglas
CREATE OR REPLACE TRIGGER INSERT_OR_UPDATE_VOTO_FORMATTING
BEFORE INSERT OR UPDATE ON VOTO
FOR EACH ROW
DECLARE
    form_uf_id UF.ID_UF%TYPE;
    form_sigla_uf UF.SIGLA_UF%TYPE;
BEGIN
    IF :NEW.ID_ABRANGENCIA IS NULL THEN
        SELECT ID_UF INTO form_uf_id FROM UF WHERE SIGLA_UF = :NEW.SIGLA_ABRANGENCIA;
        :NEW.ID_ABRANGENCIA := form_uf_id;
    ELSIF :NEW.SIGLA_ABRANGENCIA IS NULL THEN
        SELECT SIGLA_UF INTO form_sigla_uf FROM UF WHERE ID_UF = :NEW.ID_ABRANGENCIA;
        :NEW.SIGLA_ABRANGENCIA := form_sigla_uf;
    ELSE
        SELECT ID_UF INTO form_uf_id FROM UF WHERE SIGLA_UF = :NEW.SIGLA_ABRANGENCIA;
        IF form_uf_id != :NEW.ID_ABRANGENCIA THEN
            RAISE_APPLICATION_ERROR(-20009, 'ID E SIGLA NÃO BATEM');
        END IF;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20003, 'UF NÃO ENCONTRADA');
END;
/


-- =================
--     FUNCTIONS
-- =================

--Soma e retorna todos os votos atribuidos a um candidato no turno selecionado
--Requer a chave primária de um candidato (número, id do cargo e id da abrangencia) e o turno
CREATE OR REPLACE FUNCTION VOTOS_NO_CANDIDATO (f_numero_candidato CANDIDATO.NUMERO_CANDIDATO%TYPE, f_id_cargo CARGO.ID_CARGO%TYPE, f_id_abrangencia UF.ID_UF%TYPE, f_turno VOTO.TURNO%TYPE) RETURN INT
IS
    f_votos INT;
BEGIN
    SELECT SUM(VOTOS) INTO f_votos FROM VOTO WHERE NUMERO_CANDIDATO = f_numero_candidato AND ID_CARGO = f_id_cargo AND ID_ABRANGENCIA = f_id_abrangencia AND TURNO = f_turno;
    RETURN f_votos;
END;
/

--Soma e retorna todos os votos recebidos por um partido para determinado cargo, em um dado turno, sem considerar as abrangencias
--Requer o número do partido, o id do cargo escolhido, e o turno
CREATE OR REPLACE FUNCTION VOTOS_NOS_CANDIDATOS_PARTIDO (f_numero_partido PARTIDO.NUMERO_PARTIDO%TYPE, f_id_cargo CARGO.ID_CARGO%TYPE, f_turno VOTO.TURNO%TYPE) RETURN INT
IS
    f_votos INT;
BEGIN
    SELECT SUM(VOTOS) INTO f_votos FROM VOTO WHERE NUMERO_CANDIDATO IN (SELECT NUMERO_CANDIDATO FROM CANDIDATO WHERE NUMERO_PARTIDO = f_numero_partido AND ID_CARGO = f_id_cargo) AND ID_CARGO = f_id_cargo;
    RETURN f_votos;
END;
/

--Soma e retorna todos os votos recebidos por um partido para determinado cargo, em um dado turno, dentro de uma dada abrangencia
--Requer o número do partido, o id do cargo escolhido, o id da abrangencia e o turno
CREATE OR REPLACE FUNCTION VOTOS_NOS_CANDIDATOS_PARTIDO_ABRANGENCIA (f_numero_partido PARTIDO.NUMERO_PARTIDO%TYPE, f_id_cargo CARGO.ID_CARGO%TYPE, f_id_abrangencia UF.ID_UF%TYPE, f_turno VOTO.TURNO%TYPE) RETURN INT
IS
    f_votos INT;
BEGIN
    SELECT SUM(VOTOS) INTO f_votos FROM VOTO WHERE NUMERO_CANDIDATO IN (SELECT NUMERO_CANDIDATO FROM CANDIDATO WHERE NUMERO_PARTIDO = f_numero_partido AND ID_CARGO = f_id_cargo AND ID_ABRANGENCIA = f_id_abrangencia) AND ID_CARGO = f_id_cargo AND ID_ABRANGENCIA = f_id_abrangencia AND TURNO = f_turno;
    RETURN f_votos;
END;
/