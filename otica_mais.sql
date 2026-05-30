-- ============================================================
-- PROJETO: ÓTICA MAIS -- Sistema de Gestão de Ótica
-- SGBD: Oracle Database 21c
-- EQUIPE: Felipe Rangel | Iasmim Braga
-- DISCIPLINA: Sistemas de Banco de Dados I
-- ============================================================

-- ============================================================
-- TABELA: CLIENTE
-- ============================================================
CREATE TABLE CLIENTE (
    id_cliente  NUMBER
                GENERATED ALWAYS AS IDENTITY
                (START WITH 1 INCREMENT BY 1),
    nome        VARCHAR2(100) NOT NULL,
    cpf         CHAR(11)      NOT NULL,
    telefone    VARCHAR2(15),
    email       VARCHAR2(100),
    endereco    VARCHAR2(200),
    CONSTRAINT pk_cliente  PRIMARY KEY (id_cliente),
    CONSTRAINT uq_cli_cpf  UNIQUE (cpf),
    CONSTRAINT ck_cli_cpf  CHECK (REGEXP_LIKE(cpf, '^[0-9]{11}$'))
);

-- ============================================================
-- TABELA: MEDICO
-- ============================================================
CREATE TABLE MEDICO (
    crm          VARCHAR2(15)  NOT NULL,
    nome         VARCHAR2(100) NOT NULL,
    especialidade VARCHAR2(80) NOT NULL,
    telefone     VARCHAR2(15),
    CONSTRAINT pk_medico PRIMARY KEY (crm)
);

-- ============================================================
-- TABELA: RECEITA
-- ============================================================
CREATE TABLE RECEITA (
    id_receita    NUMBER
                  GENERATED ALWAYS AS IDENTITY
                  (START WITH 1 INCREMENT BY 1),
    data_emissao  DATE          NOT NULL,
    validade      DATE          NOT NULL,
    od_esferico   NUMBER(4,2)   NOT NULL,
    od_cilindrico NUMBER(4,2),
    od_eixo       NUMBER(3)
                  CHECK (od_eixo BETWEEN 0 AND 180),
    oe_esferico   NUMBER(4,2)   NOT NULL,
    oe_cilindrico NUMBER(4,2),
    oe_eixo       NUMBER(3)
                  CHECK (oe_eixo BETWEEN 0 AND 180),
    id_cliente    NUMBER        NOT NULL,
    crm_medico    VARCHAR2(15)  NOT NULL,
    CONSTRAINT pk_receita    PRIMARY KEY (id_receita),
    CONSTRAINT fk_rec_cli    FOREIGN KEY (id_cliente)
                             REFERENCES CLIENTE (id_cliente),
    CONSTRAINT fk_rec_med    FOREIGN KEY (crm_medico)
                             REFERENCES MEDICO (crm),
    CONSTRAINT ck_rec_valid  CHECK (validade > data_emissao)
);

-- ============================================================
-- TABELA: PRODUTO (superclasse)
-- ============================================================
CREATE TABLE PRODUTO (
    id_produto   NUMBER
                 GENERATED ALWAYS AS IDENTITY
                 (START WITH 1 INCREMENT BY 1),
    tipo         CHAR(7)       NOT NULL,
    descricao    VARCHAR2(200),
    preco_venda  NUMBER(10,2)  NOT NULL,
    qtd_estoque  NUMBER        DEFAULT 0 NOT NULL,
    qtd_minima   NUMBER        DEFAULT 5 NOT NULL,
    CONSTRAINT pk_produto      PRIMARY KEY (id_produto),
    CONSTRAINT ck_prod_tipo    CHECK (tipo IN ('ARMACAO','LENTE')),
    CONSTRAINT ck_prod_preco   CHECK (preco_venda >= 0),
    CONSTRAINT ck_prod_estq    CHECK (qtd_estoque >= 0)
);

-- ============================================================
-- TABELA: ARMACAO (especialização de PRODUTO)
-- ============================================================
CREATE TABLE ARMACAO (
    id_produto  NUMBER        NOT NULL,
    marca       VARCHAR2(80)  NOT NULL,
    modelo      VARCHAR2(80),
    cor         VARCHAR2(40),
    material    VARCHAR2(60),
    CONSTRAINT pk_armacao   PRIMARY KEY (id_produto),
    CONSTRAINT fk_arm_prod  FOREIGN KEY (id_produto)
                            REFERENCES PRODUTO (id_produto)
                            ON DELETE CASCADE
);

-- ============================================================
-- TABELA: LENTE (especialização de PRODUTO)
-- ============================================================
CREATE TABLE LENTE (
    id_produto  NUMBER        NOT NULL,
    material    VARCHAR2(60)  NOT NULL,
    tipo_foco   VARCHAR2(40)  NOT NULL,
    indice      NUMBER(4,2),
    CONSTRAINT pk_lente     PRIMARY KEY (id_produto),
    CONSTRAINT fk_len_prod  FOREIGN KEY (id_produto)
                            REFERENCES PRODUTO (id_produto)
                            ON DELETE CASCADE,
    CONSTRAINT ck_len_foco  CHECK (tipo_foco IN
                            ('MONOFOCAL','BIFOCAL',
                             'PROGRESSIVA','OCUPACIONAL'))
);

-- ============================================================
-- TABELA: VENDEDOR
-- ============================================================
CREATE TABLE VENDEDOR (
    id_vendedor  NUMBER
                 GENERATED ALWAYS AS IDENTITY
                 (START WITH 1 INCREMENT BY 1),
    nome         VARCHAR2(100) NOT NULL,
    cpf          CHAR(11)      NOT NULL,
    telefone     VARCHAR2(15),
    email        VARCHAR2(100),
    CONSTRAINT pk_vendedor   PRIMARY KEY (id_vendedor),
    CONSTRAINT uq_vend_cpf   UNIQUE (cpf),
    CONSTRAINT ck_vend_cpf   CHECK (REGEXP_LIKE(cpf,'^[0-9]{11}$'))
);

-- ============================================================
-- TABELA: VENDA
-- ============================================================
CREATE TABLE VENDA (
    id_venda     NUMBER
                 GENERATED ALWAYS AS IDENTITY
                 (START WITH 1 INCREMENT BY 1),
    data_venda   DATE          DEFAULT SYSDATE NOT NULL,
    valor_total  NUMBER(10,2)  DEFAULT 0       NOT NULL,
    id_cliente   NUMBER        NOT NULL,
    id_vendedor  NUMBER        NOT NULL,
    id_receita   NUMBER,
    CONSTRAINT pk_venda      PRIMARY KEY (id_venda),
    CONSTRAINT fk_ven_cli    FOREIGN KEY (id_cliente)
                             REFERENCES CLIENTE (id_cliente),
    CONSTRAINT fk_ven_vend   FOREIGN KEY (id_vendedor)
                             REFERENCES VENDEDOR (id_vendedor),
    CONSTRAINT fk_ven_rec    FOREIGN KEY (id_receita)
                             REFERENCES RECEITA (id_receita),
    CONSTRAINT ck_ven_total  CHECK (valor_total >= 0)
);

-- ============================================================
-- TABELA: ITEM_VENDA
-- ============================================================
CREATE TABLE ITEM_VENDA (
    id_venda       NUMBER        NOT NULL,
    id_produto     NUMBER        NOT NULL,
    quantidade     NUMBER        NOT NULL,
    valor_unitario NUMBER(10,2)  NOT NULL,
    CONSTRAINT pk_item       PRIMARY KEY (id_venda, id_produto),
    CONSTRAINT fk_item_ven   FOREIGN KEY (id_venda)
                             REFERENCES VENDA (id_venda)
                             ON DELETE CASCADE,
    CONSTRAINT fk_item_prod  FOREIGN KEY (id_produto)
                             REFERENCES PRODUTO (id_produto),
    CONSTRAINT ck_item_qtd   CHECK (quantidade > 0),
    CONSTRAINT ck_item_val   CHECK (valor_unitario >= 0)
);

-- ============================================================
-- ÍNDICES ADICIONAIS
-- ============================================================
CREATE INDEX idx_receita_cliente ON RECEITA    (id_cliente);
CREATE INDEX idx_venda_cliente   ON VENDA      (id_cliente);
CREATE INDEX idx_venda_data      ON VENDA      (data_venda);
CREATE INDEX idx_item_produto    ON ITEM_VENDA (id_produto);

-- ============================================================
-- TRIGGER: Atualiza valor_total e desconta estoque
-- ============================================================
CREATE OR REPLACE TRIGGER trg_item_venda_after
AFTER INSERT ON ITEM_VENDA
FOR EACH ROW
BEGIN
    -- Atualiza o total da venda
    UPDATE VENDA
       SET valor_total = valor_total
                       + (:NEW.quantidade * :NEW.valor_unitario)
     WHERE id_venda = :NEW.id_venda;

    -- Desconta o estoque do produto
    UPDATE PRODUTO
       SET qtd_estoque = qtd_estoque - :NEW.quantidade
     WHERE id_produto = :NEW.id_produto;
END;
/

-- ============================================================
-- FIM DO SCRIPT
-- ============================================================