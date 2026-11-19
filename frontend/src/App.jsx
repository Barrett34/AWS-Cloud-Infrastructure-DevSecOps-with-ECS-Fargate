// Import React and the hooks needed by this component
// useState stores data that can change
// useEffect runs code that interacts with an external system
// such as calling our backend API

import React, { useEffect, useState } from 'react'

// Import CSS used to style this component
import './App.css';

// Import the backend API URL from our configuration file
// Keeping the API URL separate makes it easier to use
// different backend URLs for development, testing, and production

import API_URL from './config'


function App() {

  // Stores the ID returned by the backend when the API call succeeds
  // successfully with the backend
  const [successMessage, setSuccessMessage] = useState() 
  // Stores an error message if the frontend cannot communicate
  // successfully with the backend
  const [failureMessage, setFailureMessage] = useState() 
  // Run the API request when component first loads
  useEffect(() => {
    // Async function responsible for communicating with backend
    const getId = async () => {
      try {
        const resp = await fetch(API_URL)
        setSuccessMessage((await resp.json()).id)
      }
      catch(e) {
        setFailureMessage(e.message)
      }
    }
    getId()
  })

  return (
    <div className="App">
      {!failureMessage && !successMessage ? 'Fetching...' : null}
      {failureMessage ? failureMessage : null}
      {successMessage ? successMessage : null}
    </div>
  );
}

export default App;
