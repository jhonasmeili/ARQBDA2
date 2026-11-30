ALTER SESSION SET "_ORACLE_SCRIPT" = TRUE;

DROP USER TSEAdmin CASCADE;
DROP USER TSEAuditoria CASCADE;
DROP USER TSEInsersor CASCADE;
DROP USER TSEVisualizador CASCADE;

--Administrador geral do sistema, possui posse das tabelas
CREATE USER TSEAdmin IDENTIFIED BY tseroot;
GRANT ALL PRIVILEGES TO TSEAdmin;

--Usuário de auditoria geral do sistema, com poder de auditar, alterar, e excluir dados do sistema
CREATE USER TSEAuditoria IDENTIFIED BY tseaudpass;
GRANT CREATE SESSION TO TSEAuditoria;

--Usuário de inserção de dados, tendo acesso direto a inserir dados diretamente nas tabelas, e a visualiza-los para querries e verificações
CREATE USER TSEInsersor IDENTIFIED BY tseinspass;
GRANT CREATE SESSION TO TSEInsersor;

--Usuário de visualização contendo apenas permissões para as views
CREATE USER TSEVisualizador IDENTIFIED BY tsepass;
GRANT CREATE SESSION TO TSEVisualizador;