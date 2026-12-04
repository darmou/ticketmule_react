import styled from "styled-components";
import TicketBoard from "./Tickets/TicketBoard";
import React from "react";

const Dashboard = () => {
    return (
        <>
            <MainStyled>
                <div>
                    <TicketBoard/>
                </div>
            </MainStyled>
        </>
    );
};

const MainStyled = styled.div`
    overflow: hidden;
    width: 100%;
    margin: 0 auto 20px;
`;

export default Dashboard;
